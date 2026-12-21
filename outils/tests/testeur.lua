-- name: Testeur automatique
-- description: Parcourt toutes les portes du mod Chateau Secret et journalise le resultat.

LEVEL_SALLE_SECRETE = 50
LEVEL_GALERIE = 51
LEVEL_ILES = 52
LEVEL_GLACIER = 53
LEVEL_FONTAINE = 54
LEVEL_ANNEXES = 55
LEVEL_BONBONS = 56
LEVEL_MINE = 57
LEVEL_ROUTE = 58
LEVEL_VILLAGE = 59
LEVEL_FETE = 60
LEVEL_LABYRINTHE = 61
LEVEL_NUIT = 62
LEVEL_NUAGES = 63
LEVEL_EPOQUES = 64
LEVEL_COULISSES = 65
LEVEL_VALLEE = 66

local function log(msg)
    print("TEST: " .. msg)
end

local function capture(nom)
    print("CAPTURE " .. nom)
end

local function niv()
    local np = gNetworkPlayers[0]
    return np.currLevelNum, np.currAreaIndex
end

-- Cherche une porte : dans le chateau par position, ailleurs par numero de noeud.
local function trouver_porte(noeud, px, pz)
    local o = obj_get_first_with_behavior_id(id_bhvDoorWarp)
    while o ~= nil do
        if px ~= nil then
            if math.abs(o.oPosX - px) < 3 and math.abs(o.oPosZ - pz) < 3 then return o end
        elseif o.oBehParams2ndByte == noeud then
            return o
        end
        o = obj_get_next_with_same_behavior_id(o)
    end
    return nil
end

local marche = nil   -- { yaw = ... } pendant qu'on avance vers une porte

local function aller_vers(o)
    local m = gMarioStates[0]
    local yaw = o.oFaceAngleYaw
    local fx, fz = sins(yaw), coss(yaw)
    local cx, cz = o.oPosX, o.oPosZ   -- le modele de porte est centre sur son origine
    -- Choisit le cote de la porte le plus proche du centre de la salle (pas le couloir).
    local l = niv()
    local rx, rz = 0, -1000
    if l == LEVEL_CASTLE then rx, rz = -1024, 717 end
    local meilleur, dmin = nil, 1e9
    for _, s in ipairs({ 1, -1 }) do
        local x, z = cx + s * 260 * fx, cz + s * 260 * fz
        local h = find_floor_height(x, o.oPosY + 100, z)
        local d = (x - rx) ^ 2 + (z - rz) ^ 2
        if h > -10000 and math.abs(h - o.oPosY) < 60 and d < dmin then meilleur, dmin = { x = x, z = z, y = h }, d end
    end
    if meilleur == nil then
        log("ERREUR aucun sol devant la porte " .. o.oBehParams2ndByte)
        return false
    end
    m.pos.x, m.pos.y, m.pos.z = meilleur.x, meilleur.y, meilleur.z
    vec3f_set(m.vel, 0, 0, 0)
    marche = { yaw = atan2s(cz - meilleur.z, cx - meilleur.x) }
    m.faceAngle.y = marche.yaw
    set_mario_action(m, ACT_IDLE, 0)
    return true
end

local etapes = {}
local etape, timer = 1, 0
local attente = nil      -- function() -> true quand l'etape est validee
local delai_max = 0

-- FILTRE_TESTS (global, posé avant ce fichier) : ne garder que les étapes dont le nom le contient.
local finAtteinte = false   -- FILTRE_JUSQUA = "nom d'une étape" : on s'arrête après elle
local function ajouter(nom, action, condition, limite)
    if finAtteinte then return end
    if FILTRE_JUSQUA ~= nil and nom == FILTRE_JUSQUA then finAtteinte = true end
    if type(FILTRE_TESTS) == "string" and not nom:find(FILTRE_TESTS, 1, true) then return end
    if type(FILTRE_TESTS) == "table" then      -- plusieurs morceaux de nom : il suffit d'un
        local garde = false
        for _, f in ipairs(FILTRE_TESTS) do garde = garde or nom:find(f, 1, true) ~= nil end
        if not garde then return end
    end
    table.insert(etapes, { nom = nom, action = action, condition = condition, limite = limite or 600 })
end

local function dans(level, area)
    return function() local l, a = niv(); return l == level and (area == nil or a == area) end
end

local function pres_de(px, pz, rayon, level, area)
    return function()
        local m = gMarioStates[0]
        local l, a = niv()
        return l == (level or LEVEL_CASTLE) and a == (area or 1) and math.abs(m.pos.x - px) < rayon and math.abs(m.pos.z - pz) < rayon
    end
end

local function porte_noeud(n) return function() local o = trouver_porte(n); if o then return aller_vers(o) end log("ERREUR porte " .. n .. " introuvable"); return false end end
local function porte_pos(x, z) return function() local o = trouver_porte(nil, x, z); if o then return aller_vers(o) end log("ERREUR porte du hall introuvable"); return false end end
local function reste_ici() local l, a = niv(); return function() local l2, a2 = niv(); return false end end
local function placer(x, y, z, yaw, action)
    local m = gMarioStates[0]
    m.pos.x, m.pos.y, m.pos.z = x, y, z
    vec3f_set(m.vel, 0, 0, 0)
    m.forwardVel = 0
    m.faceAngle.y = yaw or m.faceAngle.y
    set_mario_action(m, action or ACT_FREEFALL, 0)
    return true
end
-- Robot marcheur : il suit une liste de points (x, z) au stick, comme un joueur, et signale
-- (ALERTE) chaque endroit où il reste bloqué, tombe de haut ou se cogne. Sert à trouver les
-- collisions ratées des rampes et des chemins. Il est invincible pendant le parcours.
parcours = nil
local function lancer_parcours(nom, pts, depart_y)
    return function()
        parcours = { nom = nom, pts = pts, i = 1, t = 0, incidents = 0, fini = false }
        local p = pts[1]
        local y = depart_y or find_floor_height(p[1], 9000, p[2])
        placer(p[1], y + 30, p[2], 0, ACT_FREEFALL)
        return true
    end
end
local function parcours_fini()
    if parcours == nil or not parcours.fini then return false end
    if parcours.incidents > 0 then
        log(string.format("ECHEC robot %s : %d incident(s) (voir les ALERTE)", parcours.nom, parcours.incidents))
    else
        log(string.format("  robot %s : parcours propre en %d images", parcours.nom, parcours.t))
    end
    return true
end
local suivie, depart = nil, nil
local function plateforme_proche(nom, x, z, y)
    local modele = smlua_model_util_get_id(nom)
    local o, meilleure, dmin = obj_get_first(OBJ_LIST_SURFACE), nil, 1e9
    while o ~= nil do
        if obj_has_model_extended(o, modele) ~= 0 then
            local d = (o.oPosX - x) ^ 2 + (o.oPosZ - z) ^ 2 + (y and (o.oPosY - y) ^ 2 or 0)
            if d < dmin then meilleure, dmin = o, d end
        end
        o = obj_get_next(o)
    end
    return meilleure
end


ajouter("aller au hall", function() warp_to_level(LEVEL_CASTLE, 1, 0); return true end, dans(LEVEL_CASTLE, 1))
ajouter("verrou Galerie (0 etoile)", porte_pos(-2106, 936), nil, 240)   -- doit rester dans le hall
ajouter("porte Galerie", porte_pos(-2106, 936), dans(LEVEL_GALERIE, 1))
ajouter("donner 20 etoiles", function() return true end, function() return true end, 5)
ajouter("galerie -> cuisine", porte_noeud(0x0B), dans(LEVEL_GALERIE, 6))
ajouter("cuisine -> galerie", porte_noeud(0x0A), dans(LEVEL_GALERIE, 1))
ajouter("galerie -> bibliotheque", porte_noeud(0x0C), dans(LEVEL_GALERIE, 7))
ajouter("bibliotheque -> galerie", porte_noeud(0x0A), dans(LEVEL_GALERIE, 1))
ajouter("galerie -> labyrinthe", porte_noeud(0x0D), dans(LEVEL_GALERIE, 4))
ajouter("labyrinthe -> galerie", porte_noeud(0x0A), dans(LEVEL_GALERIE, 1))
ajouter("galerie -> hall", porte_noeud(0x0A), dans(LEVEL_CASTLE, 1))
ajouter("retour devant porte Galerie", function() return true end, pres_de(-1894, 724, 60), 200)
ajouter("hall -> Tour", porte_pos(58, 937), dans(LEVEL_GALERIE, 5))
ajouter("Tour : plateaux mobiles poses", function() return true end,
    function() return plateforme_proche("plateau_tour_geo", -800, -550) ~= nil end, 120)
ajouter("Tour : l'ascenseur monte Mario a la corniche", function()
        suivie = plateforme_proche("plateau_tour_geo", -800, -550)
        if suivie == nil then return false end
        return placer(suivie.oPosX, suivie.oPosY + 50, suivie.oPosZ, 0, ACT_FREEFALL)
    end,
    function() local m = gMarioStates[0]; return m.pos.y > 1400 and math.abs(m.pos.z + 550) < 200 end, 400)
ajouter("Tour : la navette emporte Mario", function()
        suivie = plateforme_proche("plateau_tour_geo", 0, 0, 1500)
        depart = suivie.oPosZ
        return placer(suivie.oPosX, suivie.oPosY + 50, suivie.oPosZ, 0, ACT_FREEFALL)
    end,
    function()
        local m = gMarioStates[0]
        return math.abs(suivie.oPosZ - depart) > 300 and math.abs(m.pos.z - suivie.oPosZ) < 150 and m.pos.y > 1450
    end, 300)
ajouter("Tour -> hall", porte_noeud(0x0A), dans(LEVEL_CASTLE, 1))
ajouter("retour devant porte Tour", function() return true end, pres_de(-154, 725, 60), 200)
for i, nom in ipairs({ "galerie", "cuisine geante", "bibliotheque geante", "labyrinthe", "tour", "cuisine", "bibliotheque" }) do
    ajouter("visite " .. nom, function() warp_to_warpnode(LEVEL_GALERIE, i, 0, 0x09); return true end, dans(LEVEL_GALERIE, i))
end
-- La Cuisine (zone 2) et la Bibliothèque (zone 3) : salles_aile.lua, docs/cuisine_bibliotheque.md
local function au_sol() return (gMarioStates[0].action & ACT_FLAG_AIR) == 0 end
local function sa_bit(b)
    return function() return save_file_get_star_flags(get_current_save_file_num() - 1, COURSE_SA - 1) & (1 << b) ~= 0 end
end
local vapeurPosee = false
-- La Cuisine à taille normale (zone 6) : le mini-champignon caché sur le buffet mène à la cuisine géante.
local function objet_modele(nom)
    local modele = smlua_model_util_get_id(nom)
    for _, liste in ipairs({ OBJ_LIST_GENACTOR, OBJ_LIST_SURFACE }) do
        local o = obj_get_first(liste)
        while o ~= nil do
            if obj_has_model_extended(o, modele) ~= 0 then return o end
            o = obj_get_next(o)
        end
    end
    return nil
end
-- un saut au stick (A tenu) de (x0, y0, z0) vers (x1, z1), atterrissage attendu à la hauteur y1
local function saut(nom, x0, y0, z0, x1, z1, y1, vitesse)
    ajouter(nom, function()
            local m = gMarioStates[0]
            local yaw = atan2s(z1 - z0, x1 - x0)
            placer(x0, y0 + 5, z0, yaw, ACT_IDLE)
            m.forwardVel = vitesse or 16
            set_mario_action(m, ACT_JUMP, 0)
            pousser = { yaw = yaw, tenirA = 20 }
            return true
        end, function()
            local m = gMarioStates[0]
            local ok = au_sol() and timer > 5 and math.abs(m.pos.y - y1) < 5
            if ok or au_sol() and timer > 5 then pousser = nil end
            return ok
        end, 120)
end
local function revenu_salle(zone)
    return function()
        if get_dialog_id() ~= -1 then reset_dialog_render_state() end
        return dans(LEVEL_GALERIE, zone)() and timer > 30
    end
end
ajouter("cuisine normale : entree", function() warp_to_warpnode(LEVEL_GALERIE, 6, 0, 0x09); return true end, dans(LEVEL_GALERIE, 6))
ajouter("cuisine normale : le mini-champignon est sur le buffet", function() return true end, function()
        local o = objet_modele("mini_champignon_geo")
        return o ~= nil and math.abs(o.oPosX - 330) < 5 and o.oPosY > 415 and math.abs(o.oPosZ + 1730) < 5
    end, 60)
saut("cuisine normale : de la cuisiniere a l'etagere a epices", -975, 130, -1300, -975, -1500, 310)
saut("cuisine normale : de l'etagere au haut du buffet", -470, 310, -1720, -200, -1720, 420)
ajouter("cuisine normale : le mini-champignon fait rapetisser Mario -> cuisine geante", function()
        return placer(330, 425, -1730, 0, ACT_IDLE)
    end, function() return dans(LEVEL_GALERIE, 2)() and au_sol() end, 300)
ajouter("cuisine : entree", function() warp_to_warpnode(LEVEL_GALERIE, 2, 0, 0x09); vapeurPosee = false; return true end,
    dans(LEVEL_GALERIE, 2))
ajouter("cuisine : la vapeur de la marmite porte Mario au-dessus de l'etagere", function() return true end, function()
        local m = gMarioStates[0]
        -- on attend le début d'une bouffée de la première marmite, puis on lâche Mario au-dessus
        if not vapeurPosee and get_global_timer() % 150 == 2 then
            placer(-1600, 900, -1600, 0, ACT_FREEFALL); vapeurPosee = true
        end
        return vapeurPosee and m.pos.y > 1700
    end, 400)
ajouter("cuisine : hors de la vapeur, on se pose sur l'etagere", function() return placer(-2050, 1800, -1300, 0, ACT_FREEFALL) end,
    function() local m = gMarioStates[0]; return au_sol() and math.abs(m.pos.y - 1600) < 5 end, 120)
ajouter("cuisine : la plaque brule", function() return placer(-1600, 700, -750, 0, ACT_FREEFALL) end,
    function()
        local m = gMarioStates[0]
        if m.action ~= ACT_LAVA_BOOST then return false end
        placer(0, 0, 0, 0, ACT_FREEFALL); m.health = 0x880; m.hurtCounter = 0     -- (sinon il rebondit encore)
        return true
    end, 90)
ajouter("cuisine : la poele emporte Mario", function()
        gMarioStates[0].health = 0x880
        suivie = plateforme_proche("poele_geo", -1450, -3450)
        if suivie == nil then log("ERREUR aucune poele"); return false end
        depart = suivie.oPosX
        return placer(suivie.oPosX, suivie.oPosY + 50, suivie.oPosZ, 0, ACT_FREEFALL)
    end,
    function()
        local m = gMarioStates[0]
        return math.abs(suivie.oPosX - depart) > 250 and math.abs(m.pos.x - suivie.oPosX) < 120 and m.pos.y > 1650
    end, 300)
ajouter("cuisine : la poele qui monte arrive au-dessus du buffet", function()
        suivie = plateforme_proche("poele_geo", -650, -3120)
        return suivie ~= nil and placer(suivie.oPosX, suivie.oPosY + 50, suivie.oPosZ, 0, ACT_FREEFALL)
    end, function() local m = gMarioStates[0]; return au_sol() and m.pos.y > 2150 end, 300)
ajouter("cuisine : etoile du bocal -> on ressort dans la cuisine normale", function() return placer(450, 2300, -3550, 0, ACT_FREEFALL) end,
    function() return sa_bit(1)() and revenu_salle(6)() end, 600)
ajouter("cuisine normale : Mario reprend sa taille", function() return true end,
    function() return gMarioStates[0].marioObj.header.gfx.scale.x == 1 and timer > 30 end, 200)
ajouter("cuisine normale : de nouveau le champignon -> cuisine geante", function()
        return placer(330, 425, -1730, 0, ACT_IDLE)
    end, function() return dans(LEVEL_GALERIE, 2)() and au_sol() end, 300)
ajouter("cuisine geante : Start > Quitter le niveau -> cuisine normale", function()
        level_trigger_warp(gMarioStates[0], WARP_OP_EXIT); return true
    end, revenu_salle(6), 600)
local echelleSuivie = nil
-- (les mécanismes sont lus sur les objets : un mod ne voit pas les fonctions d'un autre)
local function livres_sortis()
    local o = plateforme_proche("livre_marche_geo", 1800, -1100)
    return o ~= nil and o.oPosX < 1900
end
local function echelle()
    local modele = smlua_model_util_get_id("echelle_geo")
    local o = obj_get_first(OBJ_LIST_POLELIKE)
    while o ~= nil do
        if obj_has_model_extended(o, modele) ~= 0 then return o end
        o = obj_get_next(o)
    end
    return nil
end
local function echelle_z() local o = echelle(); return o and o.oPosZ or 0 end
-- La Bibliothèque à taille normale (zone 7) : le livre doré ouvre un pan de bibliothèque, derrière
-- lequel attend le mini-champignon.
local function pan_biblio() return objet_modele("porte_biblio_geo") end
ajouter("bibliotheque normale : entree (secret referme)", function()
        if _G.AileTests then _G.AileTests.fermer_secret() end
        warp_to_warpnode(LEVEL_GALERIE, 7, 0, 0x09); return true
    end, function() return dans(LEVEL_GALERIE, 7)() and pan_biblio() ~= nil end)
ajouter("bibliotheque normale : le pan ferme la niche", function()
        pousser = { yaw = 0x4000 }; return placer(850, 0, -950, 0x4000, ACT_IDLE)
    end, function()
        local m = gMarioStates[0]
        if timer < 60 then return false end
        pousser = nil
        return dans(LEVEL_GALERIE, 7)() and m.pos.x < 1045
    end, 120)
ajouter("bibliotheque normale : un coup sur le livre dore fait pivoter le pan", function()
        placer(930, 0, -1250, 0x4000, ACT_IDLE); set_mario_action(gMarioStates[0], ACT_PUNCHING, 0); return true
    end, function()
        local o = pan_biblio()
        return o ~= nil and o.oFaceAngleYaw == 0x4000
    end, 120)
ajouter("bibliotheque normale : on entre dans la niche, le mini-champignon -> bibliotheque geante", function()
        pousser = { yaw = 0x4000 }; return placer(850, 0, -950, 0x4000, ACT_IDLE)
    end, function()
        if dans(LEVEL_GALERIE, 3)() then pousser = nil; return au_sol() end
        return false
    end, 400)
ajouter("bibliotheque : entree", function() warp_to_warpnode(LEVEL_GALERIE, 3, 0, 0x09); return true end, dans(LEVEL_GALERIE, 3))
ajouter("bibliotheque : sans le livre d'or, pas d'escalier", function() return placer(1600, 1300, -3300, 0, ACT_FREEFALL) end,
    function() local m = gMarioStates[0]; return au_sol() and m.pos.y < 50 end, 150)
ajouter("bibliotheque : un coup sur le livre d'or fait sortir les livres", function()
        placer(1690, 0, -600, 0x4000, ACT_IDLE); set_mario_action(gMarioStates[0], ACT_PUNCHING, 0); return true
    end, livres_sortis, 60)
ajouter("bibliotheque : on tient sur le dernier livre", function() return placer(1620, 1250, -3300, 0, ACT_FREEFALL) end,
    function() local m = gMarioStates[0]; return au_sol() and math.abs(m.pos.y - 1100) < 5 end, 120)
ajouter("bibliotheque : du dernier livre, on passe sur la mezzanine", function() return placer(1600, 1300, -3700, 0, ACT_FREEFALL) end,
    function() local m = gMarioStates[0]; return au_sol() and math.abs(m.pos.y - 1250) < 5 end, 120)
ajouter("bibliotheque : les livres rentrent apres 10 secondes", function() return placer(1620, 1250, -2420, 0, ACT_FREEFALL) end,
    function() local m = gMarioStates[0]; return not livres_sortis() and m.pos.y < 100 end, 500)
ajouter("bibliotheque : l'echelle emporte Mario", function() return true end, function()
        local m = gMarioStates[0]
        local z = echelle_z()
        if echelleSuivie == nil and z < -3600 then
            placer(-1680, 1800, z, 0x8000, ACT_FREEFALL); echelleSuivie = m.pos.z
        end
        return echelleSuivie ~= nil and (m.action & ACT_FLAG_ON_POLE) ~= 0 and m.pos.z - echelleSuivie > 800
    end, 600)
ajouter("bibliotheque : du haut de l'echelle, on saute sur le plus haut rayon", function() return true end, function()
        local m = gMarioStates[0]
        if echelle_z() > -1200 and (m.action & ACT_FLAG_ON_POLE) ~= 0 then
            m.pos.y = 2500; placer(m.pos.x, 2500, m.pos.z, 0, ACT_WALL_KICK_AIR)
        end
        return au_sol() and math.abs(m.pos.y - 2680) < 5
    end, 700)
ajouter("bibliotheque : etoile du plus haut rayon -> on ressort dans la bibliotheque normale", function()
        return placer(-1620, 2700, -800, 0, ACT_FREEFALL)
    end, function() return sa_bit(2)() and revenu_salle(7)() end, 600)
ajouter("bibliotheque normale : le pan reste ouvert (pour toujours)", function()
        warp_to_warpnode(LEVEL_GALERIE, 7, 0, 0x09); return true
    end, function()
        local o = pan_biblio()
        return dans(LEVEL_GALERIE, 7)() and o ~= nil and o.oFaceAngleYaw == 0x4000 and timer > 20
    end, 200)
-- Le cachot secret (cachot.lua) : 3 pilonnages sur l'emblème du hall, la trappe, le coffre qui mord.
ajouter("cachot : retour dans le hall", function() warp_to_warpnode(LEVEL_CASTLE, 1, 0, 0x00); return true end, dans(LEVEL_CASTLE, 1), 300)
local function bulle_cachot() if get_dialog_id() ~= -1 then reset_dialog_render_state() end end
local function etoile_cachot()
    local e = obj_get_first_with_behavior_id(id_bhvSpawnedStarNoLevelExit) or obj_get_first_with_behavior_id(id_bhvStarSpawnCoordinates)
    if e ~= nil and e.oTimer > 70 then placer(e.oPosX, e.oPosY, e.oPosZ, 0, ACT_FREEFALL) end
end
local function pilonner()
    local m = gMarioStates[0]
    local y = find_floor_height(-1024, 2000, 717)
    return placer(-1024, y + 350, 717, 0, ACT_GROUND_POUND)
end
ajouter("cachot : 3 pilonnages sur l'embleme -> la trappe s'ouvre, Mario tombe dans le cachot", pilonner, function()
        local m = gMarioStates[0]
        if niv() == LEVEL_SALLE_SECRETE then return (m.action & ACT_FLAG_AIR) == 0 and m.pos.y < 200 end
        if niv() == LEVEL_CASTLE and not _G.CachotTests.trappe() and (m.action == ACT_IDLE or m.action == ACT_GROUND_POUND_LAND and m.actionTimer > 6) then
            pilonner()
        end
        if timer == 160 then capture("cachot_trappe") end
        return false
    end, 900)
local santeCachot = 0
ajouter("cachot : le coffre se reveille, saute et mord", function()
        santeCachot = gMarioStates[0].health
        return placer(0, 50, -560, 0x8000, ACT_IDLE)
    end, function()
        local m = gMarioStates[0]
        local c = _G.CachotTests.coffre()
        if timer == 60 then capture("cachot_coffre") end
        return c ~= nil and c.etat == 1 and (m.action == ACT_BACKWARD_AIR_KB or m.health < santeCachot or m.hurtCounter > 0)
    end, 600)
ajouter("cachot : un coup de poing calme le coffre -> l'etoile n5 (etoiles secretes)", function() return true end, function()
        local m = gMarioStates[0]
        local c = _G.CachotTests.coffre()
        if c == nil then return false end
        if timer % 60 == 0 then log(string.format("  coffre etat=%d x=%.0f y=%.0f z=%.0f  mario %.0f %.0f %.0f action=0x%X", c.etat, c.x, c.y, c.z, m.pos.x, m.pos.y, m.pos.z, m.action)) end
        if c.etat == 1 and (m.action & ACT_FLAG_AIR) == 0 and m.action ~= ACT_PUNCHING then
            m.pos.x, m.pos.z = c.x, c.z + 200
            m.faceAngle.y = 0x8000
            m.invincTimer = 30
            set_mario_action(m, ACT_PUNCHING, 0)
        end
        if c.etat >= 2 then bulle_cachot(); etoile_cachot() end
        local f = get_current_save_file_num() - 1
        return (save_file_get_star_flags(f, -1) & (1 << 5)) ~= 0 and niv() == LEVEL_SALLE_SECRETE
    end, 1200)
ajouter("cachot : la corde ramene sur l'embleme du hall", function() bulle_cachot(); return placer(150, 900, -110, 0x8000, ACT_FREEFALL) end, function()
        local m = gMarioStates[0]
        bulle_cachot()
        if (m.action & ACT_FLAG_ON_POLE) ~= 0 then m.marioObj.oMarioPolePos = 1700 end
        return niv() == LEVEL_CASTLE and math.abs(m.pos.x + 1024) < 400 and math.abs(m.pos.z - 717) < 400
    end, 900)

-- Les tableaux de la Grande Galerie et les nouveaux niveaux
local function devant_galerie(x, z)
    return function()
        local m = gMarioStates[0]
        local l, a = niv()
        return l == LEVEL_GALERIE and a == 1 and math.abs(m.pos.x - x) < 200 and math.abs(m.pos.z - z) < 200
    end
end
-- Les deux sorties du menu pause : « Quitter le niveau » (par le noeud de mort) et « retour au château »
local function quitter_niveau() level_trigger_warp(gMarioStates[0], WARP_OP_EXIT); return true end
local function retour_chateau() initiate_warp(LEVEL_CASTLE, 1, 0x1F, WARP_ARG_EXIT_COURSE); fade_into_special_warp(0, 0); return true end
local function bit_etoile(cours, bit)
    return function() return save_file_get_star_flags(get_current_save_file_num() - 1, cours - 1) & (1 << bit) ~= 0 end
end
local function blocs_visibles()
    local n, o = 0, obj_get_first_with_behavior_id(id_bhvHiddenObject)
    while o ~= nil do
        if o.oAction > 0 then n = n + 1 end
        o = obj_get_next_with_same_behavior_id(o)
    end
    return n
end

ajouter("galerie (tableaux)", function() warp_to_warpnode(LEVEL_GALERIE, 1, 0, 0x09); return true end, dans(LEVEL_GALERIE, 1))
ajouter("vue des tableaux", function() return placer(0, 0, 300, 0x8000, ACT_IDLE) end, nil, 60)
ajouter("saut dans le tableau des Iles", function() return placer(-860, 260, -750, 0xC000) end, dans(LEVEL_ILES, 1))
ajouter("vue Iles : depart", function() return placer(0, 0, 450, 0x8000, ACT_IDLE) end, nil, 60)
ajouter("vue Iles : sommet", function() return placer(1400, 400, -1700, 0xA000, ACT_IDLE) end, nil, 60)
ajouter("interrupteur violet", function() return placer(-2000, 150, 300, 0x8000) end, function() return blocs_visibles() >= 6 end, 200)
ajouter("vue escalier cache", function() return placer(-2000, 0, -400, 0x8000, ACT_IDLE) end, nil, 40)
ajouter("iles : plus d'etoile au sommet (une piece rouge a sa place)", function() return placer(-400, 1700, -4350, 0) end,
    function()
        local e = obj_get_first_with_behavior_id(id_bhvStar)
        while e ~= nil do
            if math.abs(e.oPosX + 400) < 300 and math.abs(e.oPosZ + 4350) < 300 then return false end
            e = obj_get_next_with_same_behavior_id(e)
        end
        return timer > 60
    end, 120)
ajouter("etoile de l'ile d'or -> retour devant le tableau", function() return placer(-2600, 1300, -2900, 0) end,
    devant_galerie(-650, -750), 900)
ajouter("etoile n3 des Iles enregistree", function() return true end, bit_etoile(COURSE_VCUTM, 3), 30)
ajouter("saut dans le tableau des Iles (2)", function() return placer(-860, 260, -750, 0xC000) end, dans(LEVEL_ILES, 1))
ajouter("iles : a l'arrivee, Mario est libre tout de suite", function() return true end, function()
        local m = gMarioStates[0]
        -- on le lance en marche : s'il n'est pas bloqué par une cinématique d'arrivée, il avance
        if timer == 20 then libreDepart = { m.pos.x, m.pos.z }; m.forwardVel = 30; set_mario_action(m, ACT_WALKING, 0) end
        return timer > 22 and dans(LEVEL_ILES, 1)() and libreDepart ~= nil and math.abs(m.pos.x - libreDepart[1]) + math.abs(m.pos.z - libreDepart[2]) > 30
    end, 60)
ajouter("iles : Start > retour au chateau -> devant le tableau", retour_chateau, devant_galerie(-650, -750), 600)
ajouter("saut dans le tableau du Glacier", function() return placer(860, 260, -750, 0x4000) end, dans(LEVEL_GLACIER, 1))
ajouter("vue Glacier : depart", function() return placer(0, 0, 2100, 0x8000, ACT_IDLE) end, nil, 60)
ajouter("vue Glacier : lac", function() return placer(-1250, 0, 400, 0x8000, ACT_IDLE) end, nil, 60)
ajouter("glacier : les 5 secrets sont poses (pont, bloc, aiguille, Bullies, pingouin)", function() return true end, function()
        local n, o = 0, obj_get_first_with_behavior_id(id_bhvHiddenStarTrigger)
        while o ~= nil do n = n + 1; o = obj_get_next_with_same_behavior_id(o) end
        return n == 5
    end, 60)
ajouter("glacier : le pingouin ramene dans sa maison debloque un secret", function()
        local p = obj_get_first_with_behavior_id(id_bhvSmallPenguin)
        if p == nil then log("ERREUR pas de pingouin"); return false end
        placer(-1500, 0, 2200, 0, ACT_IDLE)
        p.oPosX, p.oPosY, p.oPosZ = -1500, 0, 2300
        return true
    end, function()
        local p = obj_get_first_with_behavior_id(id_bhvSmallPenguin)
        if p ~= nil then p.oPosX, p.oPosZ = -1500, 2300 end      -- (il reste dans sa maison)
        local n, o = 0, obj_get_first_with_behavior_id(id_bhvHiddenStarTrigger)
        while o ~= nil do n = n + 1; o = obj_get_next_with_same_behavior_id(o) end
        return n == 4
    end, 120)
ajouter("chute du bord : pas de mort immediate", function() return placer(-1500, 0, 2560, 0, ACT_FREEFALL) end,
    function() local m = gMarioStates[0]; return gNetworkPlayers[0].currLevelNum == LEVEL_GLACIER and m.pos.y < -1200 end, 300)
ajouter("chute dans la crevasse -> retour devant le tableau", function() return placer(1350, -500, 1250, 0) end,
    devant_galerie(650, -750), 900)
ajouter("saut dans le tableau du Glacier (2)", function() return placer(860, 260, -750, 0x4000) end, dans(LEVEL_GLACIER, 1))
ajouter("glacier : Start > Quitter le niveau -> devant le tableau", quitter_niveau, devant_galerie(650, -750), 600)

-- Les Collines Sucrées v2 (troisième tableau). Le sélecteur d'étoiles est coupé pour le test.
gLevelValues.disableActs = 1
local function gaufrette_proche(x, z) return plateforme_proche("gaufrette_mobile_geo", x, z) end
local function au_sol() return (gMarioStates[0].action & ACT_FLAG_AIR) == 0 end
local function entrer_collines() return placer(-860, 260, -2500, 0xC000) end
ajouter("galerie (troisieme tableau)", function() warp_to_warpnode(LEVEL_GALERIE, 1, 0, 0x09); return true end, dans(LEVEL_GALERIE, 1))
ajouter("saut dans le tableau des Collines Sucrees", entrer_collines, dans(LEVEL_BONBONS, 1), 900)
ajouter("vue Collines : depart", function() return placer(0, 300, 6200, 0x8000, ACT_IDLE) end, nil, 90)
ajouter("pont de gaufrette : on marche dessus", function() return placer(0, 450, 4700, 0x8000, ACT_FREEFALL) end,
    function() local y = gMarioStates[0].pos.y; return au_sol() and y > 120 and y < 230 end, 120)
ajouter("gelee : Mario rebondit", function() return placer(900, 300, 2700, 0, ACT_FREEFALL) end,
    function() return gMarioStates[0].pos.y > 550 end, 150)
ajouter("super-gelee : Mario monte tres haut", function() return placer(2150, 300, 2350, 0, ACT_FREEFALL) end,
    function() return gMarioStates[0].pos.y > 2000 end, 200)
ajouter("gaufrette du caramel : Mario est emporte", function()
        suivie = gaufrette_proche(3750, 1500)
        if suivie == nil then log("ERREUR aucune gaufrette"); return false end
        depart = suivie.oPosX
        return placer(suivie.oPosX, suivie.oPosY + 50, suivie.oPosZ, 0, ACT_FREEFALL)
    end,
    function()
        local m = gMarioStates[0]
        return math.abs(suivie.oPosX - depart) > 300 and math.abs(m.pos.x - suivie.oPosX) < 150
            and math.abs(m.pos.z - suivie.oPosZ) < 150 and m.pos.y > -20
    end, 300)
ajouter("ascenseur du gateau (etage 4)", function()
        suivie = gaufrette_proche(-1130, -4800)
        if suivie == nil then log("ERREUR pas d'ascenseur"); return false end
        return placer(suivie.oPosX, suivie.oPosY + 50, suivie.oPosZ, 0, ACT_FREEFALL)
    end,
    function() local m = gMarioStates[0]; return m.pos.y > 2380 and au_sol() end, 400)
ajouter("Gros Bully present sur l'ile", function() return placer(5200, 300, 0, 0x8000, ACT_FREEFALL) end,
    function() return obj_get_first_with_behavior_id(id_bhvBigBully) ~= nil end, 60)
ajouter("nage dans le lac de chocolat", function() return placer(-4300, -600, 1000, 0xC000, ACT_WATER_IDLE) end,
    function() return (gMarioStates[0].action & ACT_GROUP_MASK) == ACT_GROUP_SUBMERGED end, 60)
ajouter("fontaine de chocolat : on tient au sommet", function() return placer(-6400, 900, -3900, 0, ACT_FREEFALL) end,
    function() local m = gMarioStates[0]; return au_sol() and m.pos.y > 740 end, 120)
ajouter("gaufrette du lac : Mario est emporte", function()
        suivie = gaufrette_proche(-3850, -3800)
        if suivie == nil then log("ERREUR aucune gaufrette sur le lac"); return false end
        depart = suivie.oPosX
        return placer(suivie.oPosX, suivie.oPosY + 50, suivie.oPosZ, 0, ACT_FREEFALL)
    end,
    function()
        local m = gMarioStates[0]
        return math.abs(suivie.oPosX - depart) > 300 and math.abs(m.pos.x - suivie.oPosX) < 150 and m.pos.y > -100
    end, 300)
-- L'épave et sa cale (zone 3)
ajouter("breche de l'epave -> cale", function() return placer(-4700, -1580, 1000, 0xC000, ACT_WATER_IDLE) end,
    dans(LEVEL_BONBONS, 3), 200)
ajouter("cale : le courant empeche de nager au fond", function() return placer(0, -900, -100, 0, ACT_WATER_IDLE) end,
    function() return gMarioStates[0].pos.y > 60 end, 150)
ajouter("cale : Mario grimpe en haut du mat", function() pousser = { haut = true }; return placer(-650, 500, 0, 0xC000, ACT_FREEFALL) end,
    function() return gMarioStates[0].action == ACT_TOP_OF_POLE end, 400)
ajouter("cale : du sommet du mat, saut sur la vergue", function()
        pousser = { yaw = 0xC000, a = 3 }; gMarioStates[0].faceAngle.y = 0xC000; return true end,
    function()
        local m = gMarioStates[0]
        return (m.action & ACT_FLAG_AIR) == 0 and m.pos.x < -820 and m.pos.y > 690 and m.action ~= ACT_TOP_OF_POLE
    end, 200)
-- (le bloc suit le minuteur réseau de la zone, qui avance en temps réel : le jeu de test tourne plus vite,
-- alors on attend que le bloc soit « réveillé » avant de sauter)
ajouter("cale : un coup de tete dans le bloc vert -> casquette de metal", function()
        pousser = nil; return placer(-1875, 840, 0, 0, ACT_IDLE) end,
    function()
        local m = gMarioStates[0]
        if obj_get_first_with_behavior_id(id_bhvMetalCap) ~= nil or (m.flags & MARIO_METAL_CAP) ~= 0 then return true end
        local b = obj_get_first_with_behavior_id(id_bhvExclamationBox)
        if b == nil or b.areaTimer > 0x7FFFFFFF then return false end
        if (m.action & ACT_FLAG_AIR) == 0 then placer(-1875, 840, 0, 0, ACT_JUMP) end
        return false
    end, 6000)
ajouter("cale : Mario prend la casquette", function()
        local c = obj_get_first_with_behavior_id(id_bhvMetalCap)
        if c == nil and (gMarioStates[0].flags & MARIO_METAL_CAP) ~= 0 then return true end
        if c == nil then log("ERREUR pas de casquette"); return false end
        return placer(c.oPosX, c.oPosY + 20, c.oPosZ, 0, ACT_FREEFALL)
    end,
    function() return (gMarioStates[0].flags & MARIO_METAL_CAP) ~= 0 end, 90)
ajouter("cale : Mario de metal descend au fond", function() return placer(400, 450, 200, 0x4000, ACT_FREEFALL) end,
    function() return gMarioStates[0].pos.y < -1400 end, 300)
ajouter("cale : etoile de l'epave -> retour devant le tableau", function() return placer(900, -1350, 450, 0) end,
    devant_galerie(-650, -2500), 900)
ajouter("etoile n3 (epave) enregistree", function() return true end, bit_etoile(COURSE_CAKE_END, 2), 30)
ajouter("retour dans la cale", function()
        gLevelValues.disableActs = 1; warp_to_warpnode(LEVEL_BONBONS, 3, 0, 0x0A); return true end, dans(LEVEL_BONBONS, 3), 600)
ajouter("cale : sortie par le trou de la poupe", function() return placer(2400, -1480, 400, 0x4000, ACT_WATER_IDLE) end,
    pres_de(-4000, 1000, 400, LEVEL_BONBONS, 1), 300)
-- La maison de Mamie Praline : la porte, le toboggan (un robot le descend), la porte du retour.
local function porte_maison()   -- on y va par dehors (le côté sud)
    robot = nil
    local o = trouver_porte(0x0B)
    if o == nil then log("ERREUR porte de la maison introuvable"); return false end
    placer(o.oPosX, 0, o.oPosZ + 260, 0x8000, ACT_IDLE)
    marche = { yaw = 0x8000 }
    return true
end
ajouter("porte de la maison -> grenier", porte_maison, dans(LEVEL_BONBONS, 2), 300)
ajouter("vue du grenier", function() return placer(0, 6000, 1200, 0x8000, ACT_IDLE) end, nil, 60)
local FIN = CHEMIN_TOBOGGAN[#CHEMIN_TOBOGGAN]
ajouter("toboggan : le robot le descend jusqu'en bas", function()
        robot = { i = 1, chutes = 0 }
        return placer(0, 6000, 600, 0x8000, ACT_WALKING)
    end,
    function()
        local m = gMarioStates[0]
        local ok = gNetworkPlayers[0].currAreaIndex == 2 and math.abs(m.pos.x - FIN[1]) < 700 and m.pos.z < FIN[3] - 100
            and m.pos.y < FIN[2] + 300
        if ok then log(string.format("  toboggan descendu en %d images, %d chute(s)", robot.temps or 0, robot.chutes)); robot = nil end
        return ok
    end, 2400)
ajouter("porte du bas -> devant la maison", porte_noeud(0x0C), pres_de(-1400, 1950, 300, LEVEL_BONBONS, 1), 300)
ajouter("re-entree dans la maison", porte_maison, dans(LEVEL_BONBONS, 2), 300)
ajouter("etoile du toboggan -> retour devant le tableau", function() return placer(FIN[1], FIN[2] + 250, FIN[3] - 1500, 0) end,
    devant_galerie(-650, -2500), 900)
ajouter("etoile n6 (toboggan) enregistree", function() return true end, bit_etoile(COURSE_CAKE_END, 5), 30)
ajouter("retour dans les Collines", entrer_collines, dans(LEVEL_BONBONS, 1), 900)
ajouter("etoile de la cerise -> retour devant le tableau", function() return placer(0, 3600, -4800, 0) end,
    devant_galerie(-650, -2500), 900)
ajouter("etoile n1 (cerise) enregistree", function() return true end, bit_etoile(COURSE_CAKE_END, 0), 30)
ajouter("encore les Collines", entrer_collines, dans(LEVEL_BONBONS, 1), 900)
ajouter("chute dans le vide -> retour devant le tableau", function() return placer(1200, 0, 7750, 0) end,
    devant_galerie(-650, -2500), 900)

-- Annexes (Arsenal, salles d'essai, route) : on entre par la porte du chateau, on ressort devant elle.
local ESSAIS = {  -- { niveau, zone, x et z de l'objet porte, x et z ou Mario ressort }
    { LEVEL_CASTLE, 1, -4200, -1464, -4200, -1164 },
    { LEVEL_CASTLE, 2, -2391, 906, -2148, 1046 },
    { LEVEL_CASTLE, 3, 900, 134, 900, -166 },
    { LEVEL_CASTLE_COURTYARD, 1, 0, -3819, 0, -3519 },
}
for i, e in ipairs(ESSAIS) do
    ajouter("aller vers annexe " .. i, function()
        warp_to_level(e[1], e[2], 0); return true end, dans(e[1], e[2]))
    if i == 2 then
        -- Le Salon des Voyageurs : fermé tant qu'on n'y est pas arrivé par le tableau de la mairie.
        ajouter("salon : la porte du chateau est fermee avant la visite", porte_pos(e[3], e[4]),
            function() return timer > 150 and dans(LEVEL_CASTLE, 2)() end, 300)
        ajouter("salon : arrivee par le tableau de la mairie", function() warp_to_warpnode(LEVEL_ANNEXES, 2, 0, 0x0B); return true end,
            function() return dans(LEVEL_ANNEXES, 2)() and math.abs(gMarioStates[0].pos.z + 1500) < 200 end, 600)
        ajouter("salon : vue", function() return placer(0, 0, 0, 0x8000, ACT_IDLE) end, nil, 60)
        ajouter("salon : le tableau du village ramene a la mairie", function() return placer(0, 400, -1960, 0, ACT_FREEFALL) end,
            pres_de(-1300, -700, 300, LEVEL_VILLAGE, 3), 400)
        ajouter("salon : retour au chateau", function() warp_to_level(e[1], e[2], 0); return true end, dans(e[1], e[2]))
    end
    if i == 4 then
        -- la porte de la cour vers la route du château : 15 étoiles (plaque « 15 » au-dessus)
        ajouter("verrou route du chateau (14 etoiles)", porte_pos(e[3], e[4]), nil, 240)
        ajouter("route du chateau : avec 30 etoiles", function() warp_to_level(e[1], e[2], 0); return true end,
            function() return dans(e[1], e[2])() and timer > 40 end, 300)
    end
    ajouter("porte annexe " .. i, porte_pos(e[3], e[4]), dans(LEVEL_ANNEXES, i))
    if i == 1 then
        -- Une caisse détruite sans que Mario passe dessus (par une Bob-omb) compte comme un secret.
        ajouter("arsenal : caisse cassee par une bombe = secret", function()
                local c = obj_get_first_with_behavior_id(id_bhvBreakableBox)
                if c == nil then log("ERREUR aucune caisse"); return false end
                obj_mark_for_deletion(c)
                return placer(0, 0, 300, 0x8000, ACT_IDLE)
            end,
            function()
                local h = obj_get_first_with_behavior_id(id_bhvHiddenStar)
                return h ~= nil and h.oHiddenStarTriggerCounter >= 1
            end, 150)
    end
    if i == 4 then
        -- La route : le trou au fond de la buse ouest mène à la grotte ; le tuyau ramène sur la berge.
        ajouter("route : nage dans la buse ouest", function() return placer(-3500, -200, -3300, 0xC000, ACT_WATER_IDLE) end,
            function() return (gMarioStates[0].action & ACT_GROUP_MASK) == ACT_GROUP_SUBMERGED end, 60)
        ajouter("route : trou secret -> grotte", function() return placer(-3950, -320, -3300, 0xC000, ACT_WATER_IDLE) end,
            dans(LEVEL_ANNEXES, 5), 300)
        ajouter("grotte : vue", function() return placer(0, 0, 300, 0x8000, ACT_IDLE) end, nil, 60)
        ajouter("grotte : tuyau -> berge de la route", function() return placer(-1100, 500, 450, 0, ACT_FREEFALL) end,
            function() return niv() == LEVEL_ANNEXES and select(2, niv()) == 4 and gMarioStates[0].pos.z > -3000 end, 300)
        ajouter("retour par le trou", function() return placer(-3950, -320, -3300, 0xC000, ACT_WATER_IDLE) end,
            dans(LEVEL_ANNEXES, 5), 300)
        ajouter("grotte : etoile -> cour", function() return placer(0, 1310, -2800, 0, ACT_IDLE) end,
            dans(LEVEL_CASTLE_COURTYARD, 1), 900)
        ajouter("etoile de la grotte enregistree", function() return true end, bit_etoile(COURSE_SA, 6), 30)
        ajouter("retour sur la route", function() warp_to_level(e[1], e[2], 0); return true end, dans(e[1], e[2]))
        ajouter("porte route (2)", porte_pos(e[3], e[4]), dans(LEVEL_ANNEXES, i))
    end
    ajouter("annexe " .. i .. " -> chateau", porte_noeud(0x0A), dans(e[1], e[2]))
    ajouter("retour devant porte annexe " .. i, function() return true end, pres_de(e[5], e[6], 60, e[1], e[2]), 200)
end

-- La fontaine de la cour : pilonnage dans le bassin, etoile de la vasque, retour dans la cour.
ajouter("aller dans la cour", function() warp_to_level(LEVEL_CASTLE_COURTYARD, 1, 0); return true end, dans(LEVEL_CASTLE_COURTYARD, 1))
ajouter("pilonnage dans la fontaine", function() return placer(0, 400, -1400, 0, ACT_GROUND_POUND) end, dans(LEVEL_FONTAINE, 1), 900)
ajouter("vue fontaine", function() return placer(0, 0, 2700, 0x8000, ACT_IDLE) end, nil, 60)
ajouter("etoile de la vasque -> cour", function() return placer(0, 1500, 0, 0) end, dans(LEVEL_CASTLE_COURTYARD, 1), 900)
ajouter("etoile n1 de la fontaine enregistree", function() return true end, bit_etoile(COURSE_WMOTR, 1), 30)
ajouter("retour dans la fontaine", function() return placer(0, 400, -1400, 0, ACT_GROUND_POUND) end, dans(LEVEL_FONTAINE, 1), 900)
ajouter("fontaine : tunnel noye", function() return placer(-1125, -1300, -1800, 0x8000, ACT_WATER_IDLE) end,
    function() return (gMarioStates[0].action & ACT_GROUP_MASK) == ACT_GROUP_SUBMERGED end, 60)
ajouter("fontaine : poche d'air de la grotte", function() return placer(200, -1050, -2400, 0, ACT_FREEFALL) end,
    function() local m = gMarioStates[0]; return (m.action & ACT_GROUP_MASK) == ACT_GROUP_SUBMERGED and m.pos.y > -1300 end, 120)
ajouter("fontaine : etoile de la grotte -> cour", function() return placer(720, -945, -2840, 0, ACT_IDLE) end,
    dans(LEVEL_CASTLE_COURTYARD, 1), 900)
ajouter("etoile n3 de la fontaine enregistree", function() return true end, bit_etoile(COURSE_WMOTR, 3), 30)
ajouter("retour dans la fontaine (2)", function() return placer(0, 400, -1400, 0, ACT_GROUND_POUND) end, dans(LEVEL_FONTAINE, 1), 900)
ajouter("fontaine : Start > retour au chateau -> la cour", retour_chateau, dans(LEVEL_CASTLE_COURTYARD, 1), 600)

-- La Mine de Cristal (quatrieme tableau, mur est de la galerie). Le selecteur de la mine est coupe
-- (disableActs). Ses etoiles : n1 a 6 de BITFS, et n1 de BITDW pour les 100 pieces.
local function entrer_mine() return placer(860, 260, -2500, 0x4000) end
local function mario() return gMarioStates[0] end
ajouter("galerie (quatrieme tableau)", function() warp_to_warpnode(LEVEL_GALERIE, 1, 0, 0x09); return true end, dans(LEVEL_GALERIE, 1))
ajouter("saut dans le tableau de la Mine", entrer_mine, dans(LEVEL_MINE, 1), 900)
ajouter("mine : cage et navette posees", function() return true end, function()
        return plateforme_proche("cage_mine_geo", 700, -1300) ~= nil and plateforme_proche("plateau_tour_geo", -350, -2000) ~= nil end, 120)
ajouter("mine : la cage monte Mario au palier 1", function()
        local c = plateforme_proche("cage_mine_geo", 700, -1300)
        return placer(c.oPosX, c.oPosY + 60, c.oPosZ, 0, ACT_FREEFALL)
    end, function() return mario().pos.y > 680 and math.abs(mario().pos.x - 700) < 200 and au_sol() end, 400)
ajouter("mine : la navette du chevalement monte au palier 3", function()
        local c = plateforme_proche("plateau_tour_geo", -350, -2000)
        return placer(c.oPosX, c.oPosY + 50, c.oPosZ, 0, ACT_FREEFALL)
    end, function() return mario().pos.y > 1850 and math.abs(mario().pos.z + 2000) < 200 and au_sol() end, 400)
ajouter("mine : 100 pieces -> etoile (sans sortir)", function() mario().numCoins = 100; return true end, function()
        local e = obj_get_first_with_behavior_id(id_bhvSpawnedStarNoLevelExit)
        if e ~= nil and e.oTimer > 60 then placer(e.oPosX, e.oPosY, e.oPosZ, 0, ACT_FREEFALL) end
        return bit_etoile(COURSE_BITDW, 1)() and gNetworkPlayers[0].currLevelNum == LEVEL_MINE
    end, 900)
ajouter("mine : l'etoile n0 de BITFS n'est pas touchee", function() return true end,
    function() return not bit_etoile(COURSE_BITFS, 0)() end, 30)
ajouter("mine : chute dans le puits -> fond de la mine", function() mario().numCoins = 37; return placer(0, 300, -1300, 0, ACT_FREEFALL) end,
    dans(LEVEL_MINE, 2), 600)
ajouter("mine : on garde ses pieces en tombant dans le puits", function() return true end,
    function() return mario().numCoins >= 37 end, 30)
ajouter("mine : on tombe dans l'eau du puits", function() return true end,
    function() return (mario().action & ACT_GROUP_MASK) == ACT_GROUP_SUBMERGED or (mario().pos.y < -1100 and mario().pos.z < -3000) end, 400)
ajouter("mine : le fond du puits est bien plus bas que les galeries", function() return true end,
    function() return mario().pos.y < -1000 end, 30)
ajouter("mine : les marches du puits remontent au quai", function() return placer(-730, -100, -3210, 0, ACT_FREEFALL) end,
    function() return au_sol() and math.abs(mario().pos.y + 200) < 5 end, 200)
ajouter("mine : la cage du puits remonte Mario", function()
        local c = plateforme_proche("cage_mine_geo", 600, -3150)
        return placer(c.oPosX, c.oPosY + 60, c.oPosZ, 0, ACT_FREEFALL)
    end, function() return mario().pos.y > 1980 and au_sol() end, 500)
ajouter("mine : sortie du haut du puits -> carreau", function() return placer(1150, 2050, -3550, 0x4000, ACT_FREEFALL) end,
    function() return dans(LEVEL_MINE, 1)() and math.abs(mario().pos.z + 400) < 400 end, 400)
ajouter("mine : entree des galeries", function() return placer(-1800, 50, -3950, 0x8000, ACT_FREEFALL) end, dans(LEVEL_MINE, 2), 400)
ajouter("mine : le mur fissure ferme le filon", function() return placer(-2300, 50, -2200, 0x8000, ACT_IDLE) end,
    function() return plateforme_proche("mur_fissure_geo", -2300, -2600) ~= nil end, 120)
ajouter("mine : une explosion fait sauter le mur", function()
        spawn_non_sync_object(id_bhvExplosion, E_MODEL_EXPLOSION, -2300, 150, -2400, nil)
        return true
    end, function() return plateforme_proche("mur_fissure_geo", -2300, -2600) == nil end, 200)
ajouter("mine : etoile du filon -> retour devant le tableau", function() return placer(-2300, 260, -3300, 0) end,
    devant_galerie(650, -2500), 900)
ajouter("etoile n6 (filon) enregistree", function() return true end, bit_etoile(COURSE_BITFS, 6), 30)
ajouter("retour dans la Mine", entrer_mine, dans(LEVEL_MINE, 1), 900)
ajouter("mine : galeries -> carreau par le tunnel", function() return placer(-1800, 50, -3950, 0x8000, ACT_FREEFALL) end, dans(LEVEL_MINE, 2), 400)
ajouter("mine : le tunnel ramene au carreau", function() return placer(0, 50, 6200, 0, ACT_FREEFALL) end, dans(LEVEL_MINE, 1), 400)
ajouter("mine : chute dans le ravin -> on meurt (retour devant le tableau)", function() return placer(-3250, -1000, 3000, 0, ACT_FREEFALL) end,
    devant_galerie(650, -2500), 900)
ajouter("retour dans la Mine (apres la chute)", entrer_mine, dans(LEVEL_MINE, 1), 900)
-- La traverse sous le pont du ravin (pièce rouge) : l'échelle du bord est se pose dessus. On lâche
-- Mario au pied de l'échelle : il doit atterrir sur la traverse (y = -460), pas dans la lave.
ajouter("mine : la traverse du ravin est sous l'echelle (piece rouge)", function()
        return placer(-3080, -250, 2150, 0, ACT_FREEFALL) end,
    function() return au_sol() and math.abs(mario().pos.y + 460) < 5 and dans(LEVEL_MINE, 1)() end, 200)
-- Les rampes de la carrière, de haut en bas puis de bas en haut
local CARRIERE_ROBOT = { { 2750, 3300 }, { 2750, 3000 }, { 2750, 1800 }, { 2750, -2350 }, { 4200, -2350 }, { 5050, -2350 },
    { 5050, -700 }, { 5050, 2150 }, { 3700, 2150 } }
local CARRIERE_RETOUR = {}
for i = #CARRIERE_ROBOT, 1, -1 do table.insert(CARRIERE_RETOUR, CARRIERE_ROBOT[i]) end
ajouter("mine : robot qui descend les rampes de la carriere", lancer_parcours("descente de la carriere", CARRIERE_ROBOT), parcours_fini, 3000)
ajouter("mine : robot qui remonte les rampes de la carriere", lancer_parcours("montee de la carriere", CARRIERE_RETOUR), parcours_fini, 3000)
-- Le Wagonnet Fou : il charge, percute la roche, reste sonné ; trois pilonnages, puis l'étoile.
local function wagon_fou()
    local modele, o = smlua_model_util_get_id("wagon_fou_geo"), obj_get_first(OBJ_LIST_SURFACE)
    while o ~= nil do
        if obj_has_model_extended(o, modele) ~= 0 then return o end
        o = obj_get_next(o)
    end
    return nil
end
ajouter("mine : le Wagonnet Fou se reveille quand on entre dans l'arene", function()
        -- le robot de la carrière finit au bord de l'arène et a pu le réveiller : on le rendort au milieu
        local w = wagon_fou()
        if w ~= nil then w.oPosX, w.oPosZ, w.oAction, w.oTimer, w.oForwardVel = 4200, 0, 0, 0, 0 end
        if w ~= nil and w.oPosZ ~= 0 then return false end
        return placer(4200, -1550, -1500, 0x8000, ACT_FREEFALL)
    end,
    function() local w = wagon_fou(); return w ~= nil and w.oAction == 1 end, 300)
for coup = 1, 3 do
    ajouter("mine : le Wagonnet Fou charge et percute la roche (" .. coup .. ")", function()
            return placer(4200, -1550, -1650, 0x8000, ACT_IDLE)
        end, function()
            local w = wagon_fou()
            if w == nil then return false end
            local m = mario()
            if w.oAction == 2 and w.oForwardVel > 20 and math.abs(m.pos.x - 4650) > 50 then placer(4650, -1550, -400, 0, ACT_IDLE) end
            return w.oAction == 3
        end, 600)
    ajouter("mine : pilonnage du Wagonnet Fou (" .. coup .. ")", function()
            local w = wagon_fou()
            if w == nil then return false end
            return placer(w.oPosX, w.oPosY + 700, w.oPosZ, 0, ACT_GROUND_POUND)
        end, function() local w = wagon_fou(); return w == nil or w.oHealth == 3 - coup end, 200)
end
local etoileFouPrise = false
ajouter("mine : etoile du Wagonnet Fou -> retour devant le tableau", function() etoileFouPrise = false; return true end, function()
        local e = obj_get_first_with_behavior_id(id_bhvStarSpawnCoordinates)
        if e ~= nil and e.oTimer > 80 and not etoileFouPrise then     -- une seule fois : sinon on casse la danse
            etoileFouPrise = true
            placer(e.oPosX, e.oPosY, e.oPosZ, 0, ACT_FREEFALL)
        end
        return devant_galerie(650, -2500)()
    end, 900)
ajouter("etoile n2 (Wagonnet Fou) enregistree", function() return true end, bit_etoile(COURSE_BITFS, 2), 30)
ajouter("retour dans la Mine (apres le boss)", entrer_mine, dans(LEVEL_MINE, 1), 900)
ajouter("mine : galeries (pour le gouffre)", function() return placer(-1800, 50, -3950, 0x8000, ACT_FREEFALL) end, dans(LEVEL_MINE, 2), 400)
ajouter("mine : on ne passe pas a travers la lave du gouffre", function() return placer(2500, -1000, 800, 0, ACT_FREEFALL) end,
    function() return mario().action == ACT_LAVA_BOOST and mario().pos.y > -1520 end, 200)
ajouter("mine : la lave du gouffre tue (retour devant le tableau)", function() return true end, devant_galerie(650, -2500), 900)
ajouter("retour dans la Mine (apres le gouffre)", entrer_mine, dans(LEVEL_MINE, 1), 900)
ajouter("mine : etoile du chevalement -> retour devant le tableau", function() return placer(0, 2650, -940, 0) end,
    devant_galerie(650, -2500), 900)
ajouter("etoile n1 (chevalement) enregistree", function() return true end, bit_etoile(COURSE_BITFS, 1), 30)

-- La Grand-Route (niveau 1 de l'aventure) : portail, étoiles sans sortie, quêtes, auberge, Verger.
local function objets_modele(liste, nom)
    local modele, t = smlua_model_util_get_id(nom), {}
    local o = obj_get_first(liste)
    while o ~= nil do
        if obj_has_model_extended(o, modele) ~= 0 then table.insert(t, o) end
        o = obj_get_next(o)
    end
    return t
end
-- (le jeu fige les objets pendant la danse de l'étoile : on attend qu'elle finisse)
local function danse_finie()
    local a = gMarioStates[0].action
    return a ~= ACT_STAR_DANCE_NO_EXIT and a ~= ACT_STAR_DANCE_WATER and a ~= ACT_STAR_DANCE_EXIT and a ~= ACT_FALL_AFTER_STAR_GRAB
end
local function dans_route(zone) return function() local l, a = niv(); return l == LEVEL_ROUTE and a == zone end end
-- Va sur l'étoile qui vient d'apparaître (après son vol) ; vrai quand la bonne place est cochée,
-- sans être sorti du niveau.
local function prendre_etoile_apparue(cours, bit)
    return function()
        for _, b in ipairs({ id_bhvSpawnedStarNoLevelExit, id_bhvStarSpawnCoordinates, id_bhvStar }) do
            local e = obj_get_first_with_behavior_id(b)
            if e ~= nil and e.oTimer > 70 and (b ~= id_bhvStar or (e.oBehParams >> 24) == 7 or (e.oBehParams >> 24) == 12) then
                placer(e.oPosX, e.oPosY, e.oPosZ, 0, ACT_FREEFALL)
            end
        end
        return bit_etoile(cours, bit)() and gNetworkPlayers[0].currLevelNum == LEVEL_ROUTE and danse_finie()
    end
end
local function etoile_route(nom, x, y, z, cours, bit)
    ajouter("route : etoile " .. nom .. " (on reste dans le niveau)", function() return placer(x, y, z, 0, ACT_FREEFALL) end,
        function() return bit_etoile(cours, bit)() and gNetworkPlayers[0].currLevelNum == LEVEL_ROUTE and danse_finie() end, 400)
end
local suiteObjets = nil
local function pieces_rouges()
    local t, o = {}, obj_get_first_with_behavior_id(id_bhvRedCoin)
    while o ~= nil do table.insert(t, o); o = obj_get_next_with_same_behavior_id(o) end
    return t
end
local function epis() return objets_modele(OBJ_LIST_LEVEL, "epi_or_geo") end
local function ramasser(liste_objets, apres)   -- va sur chaque objet de la liste, un par un
    return function()
        if suiteObjets == nil then suiteObjets = liste_objets() end
        if #suiteObjets > 0 and timer % 20 == 0 then
            local o = table.remove(suiteObjets, 1)
            placer(o.oPosX, o.oPosY + 20, o.oPosZ, 0, ACT_FREEFALL)
            if #suiteObjets == 0 then suiteObjets.fin = timer + 30 end
        end
        if #suiteObjets == 0 and timer > (suiteObjets.fin or 0) then return apres() end
        return false
    end
end

ajouter("route : on efface les etoiles de la route", function()
        local f = get_current_save_file_num() - 1
        save_file_remove_star_flags(f, COURSE_TOTWC - 1, 0x7E)
        save_file_remove_star_flags(f, COURSE_BITS - 1, 0x7E)
        save_file_remove_star_flags(f, COURSE_PSS - 1, 0x04)
        return true
    end, function() return true end, 5)
ajouter("route : portail du chateau ouvert, meme sans etoile", function() etoilesForcees = 0; warp_to_warpnode(LEVEL_ANNEXES, 4, 0, 0x22); return true end,
    function() return dans(LEVEL_ANNEXES, 4)() and timer > 60 and #objets_modele(OBJ_LIST_SURFACE, "barriere_portail_geo") == 0 end, 600)
ajouter("route : le portail mene a la Grand-Route (30 etoiles pour la suite)", function()
        pousser = { yaw = 0x8000 }          -- on marche vers le sud : la barrière doit avoir disparu
        return placer(0, 0, -8600, 0x8000, ACT_IDLE)
    end, function()
        local m = gMarioStates[0]
        if dans_route(1)() then pousser = nil end
        return dans_route(1)() and m.pos.z > 13000
    end, 600)
-- Sous la cascade : depuis la planche, Mario entre à pied dans la grotte (sans être emporté)
ajouter("route : de la planche, Mario passe sous la cascade jusqu'a la grotte", function()
        pousser = { yaw = 0x8000 }
        return placer(4100, -1000, -2600, 0x8000, ACT_IDLE)
    end, function()
        local m = gMarioStates[0]
        if dans_route(1)() and m.pos.z < -3400 and m.pos.y > -1100 and m.pos.y < -900 and au_sol() and (m.action & ACT_GROUP_MASK) ~= ACT_GROUP_SUBMERGED then pousser = nil; return true end
        return false
    end, 300)
ajouter("route : dans la grotte, le bassin reste de l'eau (on y nage)", function()
        return placer(4300, -1400, -4600, 0, ACT_WATER_IDLE)
    end, function()
        local m = gMarioStates[0]
        return timer > 40 and (m.action & ACT_GROUP_MASK) == ACT_GROUP_SUBMERGED and m.pos.y < -1050 and m.pos.y > -2000
    end, 200)
-- Le robot parcourt tout le chemin de la Grand-Route, du Relais au rempart de Bourg-Champignon,
-- avec les trois rampes du col (en évitant les Thwomps) : il signale chaque collision ratée.
ajouter("route : robot sur tout le chemin, jusqu'au rempart", lancer_parcours("chemin de la Grand-Route", {
        { 0, 13800 }, { 0, 12500 }, { 250, 9500 }, { -200, 6500 }, { 300, 3500 }, { 0, 600 }, { 0, -1200 }, { 0, -2800 },
        { 250, -4200 }, { -500, -6200 }, { 300, -8200 }, { -300, -10200 }, { 500, -11800 }, { 1600, -13200 }, { 2000, -14600 },
        { 3200, -14600 }, { 3200, -15240 }, { -1600, -15240 }, { -1600, -15800 }, { -3000, -15900 }, { -3000, -16740 }, { 1600, -16740 },
        { 1600, -17300 }, { 3000, -17300 }, { 3000, -18240 }, { -1600, -18240 }, { -1600, -18800 }, { -1600, -20300 },
        { 0, -20500 } }), parcours_fini, 4500)
ajouter("route : robot qui redescend les rampes du col", lancer_parcours("descente du col", {
        { 0, -20500 }, { -1600, -20300 }, { -1600, -18800 }, { -1600, -18240 }, { 3000, -18240 }, { 3000, -17300 }, { 1600, -17300 },
        { 1600, -16740 }, { -3000, -16740 }, { -3000, -15900 }, { -1600, -15800 }, { -1600, -15240 }, { 3200, -15240 }, { 3200, -14600 }, { 2000, -14600 } }),
    parcours_fini, 2500)
ajouter("route : ailes, planches, pont et epis poses", function() return true end, function()
        return #objets_modele(OBJ_LIST_SURFACE, "planche_moulin_geo") >= 4 and #objets_modele(OBJ_LIST_SURFACE, "pont_suspendu_geo") == 1
            and #objets_modele(OBJ_LIST_LEVEL, "epi_or_geo") == 5
    end, 120)
ajouter("route : une planche du moulin monte Mario", function()
        local bas, ymin = nil, 1e9
        for _, o in ipairs(objets_modele(OBJ_LIST_SURFACE, "planche_moulin_geo")) do
            if o.oPosY < ymin and o.oVelY > 0 then bas, ymin = o, o.oPosY end
        end
        if bas == nil then return false end
        depart = bas.oPosY
        return placer(bas.oPosX, bas.oPosY + 60, bas.oPosZ, 0, ACT_FREEFALL)
    end, function() local m = gMarioStates[0]; return au_sol() and m.pos.y > depart + 500 end, 300)
etoile_route("du moulin", 5760, 2400, 6000, COURSE_TOTWC, 1)
ajouter("route : les 5 epis d'or puis le fermier -> etoile", function() suiteObjets = nil; return true end,
    ramasser(epis, function()
        local m = gMarioStates[0]
        if math.abs(m.pos.x + 2300) > 300 then placer(-2100, 0, 900, 0, ACT_IDLE) end
        return prendre_etoile_apparue(COURSE_TOTWC, 2)()
    end), 1200)
ajouter("route : course du relais -> etoile", function() return placer(450, 40, 11850, 0, ACT_IDLE) end, function()   -- la dalle de départ (route_donnees.lua)
        local m = gMarioStates[0]
        if timer == 90 then placer(-2600, 4050, -12600, 0, ACT_FREEFALL) end
        if timer < 90 then if m.action ~= ACT_IDLE then set_mario_action(m, ACT_IDLE, 0) end; return false end
        return prendre_etoile_apparue(COURSE_TOTWC, 3)()
    end, 900)
etoile_route("de la cascade", 4450, -1790, -4850, COURSE_TOTWC, 4)
etoile_route("de la cabane", -2000, 3300, -8350, COURSE_TOTWC, 6)
etoile_route("du col", 0, 3600, -20850, COURSE_BITS, 3)
-- comme un joueur : on arrive à pied par l'entrée ouest de la clairière, la garde du roi doit sortir
ajouter("route : le Roi Goomba se reveille quand on entre a pied dans la clairiere", function()
        placer(1900, 0, -8000, 0x4000, ACT_IDLE)
        pousser = { yaw = 0x4000 }
        return true
    end, function()
        local n, o = 0, obj_get_first_with_behavior_id(id_bhvGoomba)
        while o ~= nil do
            if (o.oPosX - 3900) ^ 2 + (o.oPosZ + 8000) ^ 2 < 1800 * 1800 then n = n + 1 end
            o = obj_get_next_with_same_behavior_id(o)
        end
        if n > 0 then pousser = nil end
        return n >= 6
    end, 400)
ajouter("route : le Roi Goomba (3 vagues) -> etoile", function() return placer(3900, 0, -8000, 0, ACT_IDLE) end, function()
        -- le test écrase les Goombas de la clairière
        local o = obj_get_first_with_behavior_id(id_bhvGoomba)
        while o ~= nil do
            if timer % 40 == 0 and (o.oPosX - 3900) ^ 2 + (o.oPosZ + 8000) ^ 2 < 1800 * 1800 then obj_mark_for_deletion(o) end
            o = obj_get_next_with_same_behavior_id(o)
        end
        return prendre_etoile_apparue(COURSE_BITS, 5)()
    end, 1500)
ajouter("route : les 8 pieces rouges -> etoile", function() suiteObjets = nil; return true end,
    ramasser(pieces_rouges, function() return prendre_etoile_apparue(COURSE_BITS, 2)() end), 1200)
ajouter("route : 100 pieces -> etoile", function() gMarioStates[0].numCoins = 100; return true end,
    prendre_etoile_apparue(COURSE_BITS, 4), 600)
ajouter("route : chute dans les gorges -> le torrent ramene a la source, avec de la vie", function()
        return placer(-3000, -1500, -2000, 0, ACT_FREEFALL)
    end, function() local m = gMarioStates[0]
        return dans_route(1)() and timer > 60 and (m.pos.x - 5560) ^ 2 + (m.pos.z + 4600) ^ 2 < 400 * 400 and m.health >= 0x100 end, 900)
ajouter("route : le torrent emporte Mario -> source de la riviere", function()
        return placer(5600, -2300, -2000, 0, ACT_FREEFALL)
    end, function() local m = gMarioStates[0]
        return dans_route(1)() and timer > 60 and (m.pos.x - 5560) ^ 2 + (m.pos.z + 4600) ^ 2 < 400 * 400 and m.pos.y > -100 end, 600)
ajouter("route : Start > Quitter le niveau -> debut de la Grand-Route", function()
        level_trigger_warp(gMarioStates[0], WARP_OP_EXIT); return true end, function()
        local m = gMarioStates[0]
        return dans_route(1)() and timer > 40 and math.abs(m.pos.z - 13800) < 400 and math.abs(m.pos.x) < 400
    end, 600)
ajouter("route : porte de l'auberge", function() return placer(-650, 0, 10800, 0xC000, ACT_IDLE) end, function()
        local m = gMarioStates[0]
        if dans_route(1)() and timer == 30 then local o = trouver_porte(0x0B); if o then aller_vers(o) end end
        return dans_route(2)()
    end, 600)
ajouter("route : plongeon dans le tableau du Verger", function() return placer(0, 300, -850, 0x8000, ACT_FREEFALL) end, dans_route(3), 400)
-- Le grand pommier : cinq touffes en spirale autour du tronc (180 plus haut à chaque fois), puis la
-- couronne. Chaque saut part du bord de la touffe le plus proche de la suivante, avec un petit élan.
local GP = { x = -1200, z = -3000, y = 1600 }
local function touffe(k)    -- k = 0..4 ; k = 5 : la couronne
    if k == 5 then return GP.x, GP.y + 1080, GP.z end
    local a = math.pi + k * math.pi / 2
    return GP.x + 480 * math.cos(a), GP.y + 180 * (k + 1), GP.z + 480 * math.sin(a)
end
for k = 0, 4 do
    ajouter("route : grand pommier, saut de la touffe " .. k .. " a la " .. (k == 4 and "couronne" or ("touffe " .. (k + 1))), function()
            local m = gMarioStates[0]
            local x0, y0, z0 = touffe(k)
            local x1, y1, z1 = touffe(k + 1)
            local d = math.sqrt((x1 - x0) ^ 2 + (z1 - z0) ^ 2)
            local bord = (k == 4) and 0 or 130
            local yaw = atan2s(z1 - z0, x1 - x0)
            placer(x0 + (x1 - x0) / d * bord, y0 + 5, z0 + (z1 - z0) / d * bord, yaw, ACT_IDLE)
            m.forwardVel = (k == 4) and 16 or 24
            set_mario_action(m, ACT_JUMP, 0)
            pousser = { yaw = yaw, tenirA = 20 }
            return true
        end, function()
            local m = gMarioStates[0]
            local x1, y1, z1 = touffe(k + 1)
            local ok = au_sol() and timer > 5 and math.abs(m.pos.y - y1) < 5
                and (m.pos.x - x1) ^ 2 + (m.pos.z - z1) ^ 2 < (k == 4 and 300 or 150) ^ 2
            if ok or au_sol() and timer > 5 then pousser = nil end
            return ok
        end, 120)
end
-- Le Verger est un petit niveau : une étoile fait ressortir du tableau de l'auberge (menu de sauvegarde)
local function devant_verger()
    local m = gMarioStates[0]
    if get_dialog_id() ~= -1 then reset_dialog_render_state() end
    return dans_route(2)() and math.abs(m.pos.x) < 400 and m.pos.z < 0 and timer > 30
end
ajouter("route : etoile du grand pommier -> on ressort du tableau de l'auberge", function()
        pousser = nil
        local x, y, z = touffe(5)
        return placer(x, y + 5, z, 0, ACT_IDLE)
    end, function()
        local m = gMarioStates[0]
        -- un vrai saut (A tenu) depuis la couronne
        if dans_route(3)() and au_sol() and timer > 10 and timer < 14 then pousser = { tenirA = 20 }; set_mario_action(m, ACT_JUMP, 0) end
        if not dans_route(3)() then pousser = nil end
        return bit_etoile(COURSE_BITS, 6)() and devant_verger()
    end, 900)
ajouter("route : plongeon dans le tableau du Verger (apres l'etoile)", function() return placer(0, 300, -850, 0x8000, ACT_FREEFALL) end, dans_route(3), 400)
ajouter("route : 8 pommes d'or -> etoile du Verger -> on ressort du tableau", function() suiteObjets = nil; return true end,
    ramasser(pieces_rouges, function()
        -- (pas pendant la chute après la prise de l'étoile : on casserait la danse, et la sortie)
        local a = gMarioStates[0].action
        if dans_route(3)() and a ~= ACT_FALL_AFTER_STAR_GRAB and (a & ACT_GROUP_MASK) ~= ACT_GROUP_CUTSCENE then
            prendre_etoile_apparue(COURSE_PSS, 2)()
        end
        return bit_etoile(COURSE_PSS, 2)() and devant_verger()
    end), 1500)
ajouter("route : plongeon dans le tableau du Verger (avant la chute)", function() return placer(0, 300, -850, 0x8000, ACT_FREEFALL) end, dans_route(3), 400)
ajouter("route : chute du Verger -> retour a l'auberge", function() return placer(0, -2000, 2300, 0, ACT_FREEFALL) end,
    dans_route(2), 900)
ajouter("route : plongeon dans le tableau du Verger (2)", function() return placer(0, 300, -850, 0x8000, ACT_FREEFALL) end, dans_route(3), 400)
ajouter("route : Verger, Start > Quitter le niveau -> l'auberge", quitter_niveau, function() return dans_route(2)() and timer > 30 end, 600)
ajouter("route : auberge -> dehors", porte_noeud(0x0A), dans_route(1), 600)
ajouter("route : 9 + 2 etoiles comptees", function() return true end, function()
        local f = get_current_save_file_num() - 1
        local n = 0
        for _, c in ipairs({ { COURSE_TOTWC, 0x5E }, { COURSE_BITS, 0x7C }, { COURSE_PSS, 0x04 } }) do
            local b = save_file_get_star_flags(f, c[1] - 1) & c[2]
            while b ~= 0 do n = n + (b & 1); b = b >> 1 end
        end
        return n == 11
    end, 30)
ajouter("route : l'arche du sud ramene a la route du chateau", function() return placer(0, 0, 14400, 0, ACT_WALKING) end, function()
        local m = gMarioStates[0]
        if dans_route(1)() and m.action ~= ACT_WALKING then set_mario_action(m, ACT_WALKING, 0); m.forwardVel = 20 end
        if dans_route(1)() then m.faceAngle.y = 0; m.forwardVel = 20 end
        return dans(LEVEL_ANNEXES, 4)()
    end, 600)
-- Bourg-Champignon (niveau 2 de l'aventure) : la grande porte du col, les 12 étoiles, les quêtes,
-- le clocher, la mairie (ses tableaux : voir plus bas) et les égouts. Les habitants « parlent » par create_dialog_box
-- (le mod réagit au dialogue avec HOOK_ON_DIALOG), et on ferme la bulle aussitôt.
local function dans_village(zone) return function() local l, a = niv(); return l == LEVEL_VILLAGE and a == zone end end
local function fermer_bulle() if get_dialog_id() ~= -1 then reset_dialog_render_state() end end
local function prendre_etoile_village(cours, bit)
    return function()
        fermer_bulle()
        for _, b in ipairs({ id_bhvSpawnedStarNoLevelExit, id_bhvStarSpawnCoordinates }) do
            local e = obj_get_first_with_behavior_id(b)
            if e ~= nil and e.oTimer > 70 then placer(e.oPosX, e.oPosY, e.oPosZ, 0, ACT_FREEFALL) end
        end
        return bit_etoile(cours, bit)() and gNetworkPlayers[0].currLevelNum == LEVEL_VILLAGE and danse_finie()
    end
end
local function etoile_village(nom, x, y, z, cours, bit)
    ajouter("village : etoile " .. nom .. " (on reste dans le niveau)", function() return placer(x, y, z, 0, ACT_FREEFALL) end,
        function() return bit_etoile(cours, bit)() and gNetworkPlayers[0].currLevelNum == LEVEL_VILLAGE and danse_finie() end, 400)
end
local function toads_caches()
    local t, o = {}, obj_get_first(OBJ_LIST_LEVEL)
    while o ~= nil do
        if obj_has_model_extended(o, E_MODEL_TOAD) ~= 0 then table.insert(t, o) end
        o = obj_get_next(o)
    end
    return t
end
local function compter_bits(liste)
    local f, n = get_current_save_file_num() - 1, 0
    for _, c in ipairs(liste) do
        local b = save_file_get_star_flags(f, c[1] - 1) & c[2]
        while b ~= 0 do n = n + (b & 1); b = b >> 1 end
    end
    return n
end
local ETOILES_DU_VILLAGE = { { COURSE_BITDW, 0x7C }, { COURSE_PSS, 0x78 }, { COURSE_COTMC, 0x70 } }

ajouter("village : on efface les etoiles du village", function()
        local f = get_current_save_file_num() - 1
        for _, c in ipairs(ETOILES_DU_VILLAGE) do save_file_remove_star_flags(f, c[1] - 1, c[2]) end
        pousser = nil
        return true
    end, function() return compter_bits(ETOILES_DU_VILLAGE) == 0 end, 5)
ajouter("village : la grande porte ouverte du col mene au bourg", function() warp_to_warpnode(LEVEL_ROUTE, 1, 0, 0x0C); return true end,
    function()
        local m = gMarioStates[0]
        if dans_route(1)() and timer > 40 then pousser = { yaw = 0x8000 } end
        if dans_village(1)() then pousser = nil end
        return dans_village(1)() and math.abs(m.pos.z - 7000) < 400
    end, 900)
ajouter("village : roue du moulin a eau et 8 aubes posees", function() return true end, function()
        return #objets_modele(OBJ_LIST_SURFACE, "planche_moulin_geo") == 8 and #objets_modele(OBJ_LIST_DEFAULT, "roue_moulin_geo") == 1
    end, 120)
ajouter("village : une aube de la roue monte Mario", function()
        local bas, ymin = nil, 1e9
        for _, o in ipairs(objets_modele(OBJ_LIST_SURFACE, "planche_moulin_geo")) do
            if o.oPosY < ymin and o.oPosY > -100 and o.oVelY > 0 then bas, ymin = o, o.oPosY end
        end
        if bas == nil then return false end
        depart = bas.oPosY
        return placer(bas.oPosX, bas.oPosY + 60, bas.oPosZ, 0, ACT_FREEFALL)
    end, function() local m = gMarioStates[0]; return au_sol() and m.pos.y > depart + 500 end, 300)
etoile_village("de la roue (grenier)", 4750, 1610, -6700, COURSE_PSS, 6)
etoile_village("du chemin de ronde", -7250, 2220, -7250, COURSE_COTMC, 5)
-- (Mario flotte dans le bassin : on vérifie que le trou du fond est bien ouvert, jusqu'à la salle)
ajouter("village : le puits secret au fond du bassin est ouvert", function() return placer(-410, 200, 2990, 0, ACT_FREEFALL) end,
    function() return dans_village(1)() and find_floor_height(-410, 0, 2990) < -500 end, 60)
etoile_village("de la fontaine (salle secrete)", -1750, -800, 3000, COURSE_PSS, 5)
ajouter("village : le facteur, 3 lettres -> etoile", function() placer(-700, 0, 900, 0x8000, ACT_IDLE); create_dialog_box(DIALOG_140); return true end,
    function()
        fermer_bulle()
        if timer == 40 then placer(5650, 30, -2000, 0x4000, ACT_FREEFALL) end
        if timer == 80 then placer(700, 30, -6300, 0x8000, ACT_FREEFALL) end
        if timer == 120 then placer(-4250, 1760, -4100, 0x8000, ACT_FREEFALL) end
        if timer < 160 then return false end
        return prendre_etoile_village(COURSE_BITDW, 2)()
    end, 900)
ajouter("village : cache-cache, les 5 copains de Pipo -> etoile", function()
        suiteObjets = nil
        placer(-350, 0, 4500, 0x8000, ACT_IDLE)
        create_dialog_box(DIALOG_144)
        return true
    end, function()
        fermer_bulle()
        if timer < 30 then return false end
        return ramasser(toads_caches, prendre_etoile_village(COURSE_BITDW, 3))()
    end, 1200)
ajouter("village : le marchand refuse 140 pieces", function()
        local m = gMarioStates[0]
        placer(1300, 0, 2200, 0x4000, ACT_IDLE)
        m.numCoins = 140
        create_dialog_box(DIALOG_141)
        return true
    end, function()
        fermer_bulle()
        return timer > 120 and gMarioStates[0].numCoins == 140
    end, 300)
ajouter("village : le marchand vend son tresor pour 150 pieces", function()
        local m = gMarioStates[0]
        placer(1300, 0, 2200, 0x4000, ACT_IDLE)
        m.numCoins = 160
        create_dialog_box(DIALOG_141)
        return true
    end, function()
        if timer == 25 and gMarioStates[0].numCoins > 20 then log("ECHEC marchand : les 150 pieces ne sont pas retirees") end
        return prendre_etoile_village(COURSE_BITDW, 5)()
    end, 900)
ajouter("village : course sur les toits -> etoile", function() return placer(-2200, 420, -2100, 0, ACT_IDLE) end, function()
        local m = gMarioStates[0]
        if timer == 90 then placer(-5050, 2560, -6250, 0, ACT_FREEFALL) end
        if timer < 90 then if m.action ~= ACT_IDLE then set_mario_action(m, ACT_IDLE, 0) end; return false end
        return prendre_etoile_village(COURSE_BITDW, 6)()
    end, 900)
ajouter("village : le bebe pingouin rapporte a sa maman -> etoile", function()
        local b = obj_get_first_with_behavior_id(id_bhvSmallPenguin)
        if b == nil then log("ECHEC pas de bebe pingouin"); return false end
        placer(b.oPosX, b.oPosY + 20, b.oPosZ + 60, 0x8000, ACT_IDLE)
        return true
    end, function()
        local m = gMarioStates[0]
        local b = obj_get_first_with_behavior_id(id_bhvSmallPenguin)
        if timer < 30 and b ~= nil and m.heldObj == nil then
            -- le bébé se promène : on se remet juste derrière lui, face à lui, et on appuie sur B
            placer(b.oPosX, b.oPosY + 20, b.oPosZ + 60, 0x8000, ACT_IDLE)
            if timer == 29 then pousser = { b = 3 } end
        end
        if timer == 45 then
            pousser = nil
            if m.heldObj == nil then log("  (Mario n'a pas pris le bebe)") end
            placer(6100, 30, 2000, 0x4000, ACT_HOLD_FREEFALL)
        end
        if timer > 60 and timer % 10 == 0 then pousser = { a = 2 } end
        if timer < 60 then return false end
        return prendre_etoile_village(COURSE_PSS, 3)()
    end, 1200)
ajouter("village : 8 pieces rouges -> etoile", function() pousser = nil; suiteObjets = nil; return true end,
    ramasser(pieces_rouges, function() return prendre_etoile_village(COURSE_COTMC, 4)() end), 1200)
ajouter("village : porte du clocher", function() return placer(2200, 0, -3000, 0x8000, ACT_IDLE) end, function()
        if dans_village(1)() and timer == 30 then local o = trouver_porte(0x0B); if o then aller_vers(o) end end
        return dans_village(2)()
    end, 600)
ajouter("village : engrenages du clocher poses", function() return true end, function()
        return #objets_modele(OBJ_LIST_SURFACE, "engrenage_geo") == 2 and #objets_modele(OBJ_LIST_DEFAULT, "engrenage_deco_geo") == 2
    end, 120)
ajouter("village : attaque au sol sur la cloche -> etoile", function()
        placer(0, 4500, 0, 0, ACT_FREEFALL)
        set_mario_action(gMarioStates[0], ACT_GROUND_POUND, 0)
        return true
    end, prendre_etoile_village(COURSE_BITDW, 4), 900)
ajouter("village : clocher -> dehors", porte_noeud(0x0A), dans_village(1), 600)
ajouter("village : porte de la mairie scellee (29 etoiles)", function() return placer(0, 0, 600, 0x8000, ACT_IDLE) end, function()
        if dans_village(1)() and timer == 30 then local o = trouver_porte(0x0C); if o then aller_vers(o) end end
        if dans_village(3)() then log("ECHEC mairie : la porte s'ouvre avec 29 etoiles") end
        return timer > 300 and dans_village(1)()
    end, 400)
ajouter("village : porte de la mairie (30 etoiles)", function() return placer(0, 0, 600, 0x8000, ACT_IDLE) end, function()
        if dans_village(1)() and timer == 30 then local o = trouver_porte(0x0C); if o then aller_vers(o) end end
        return dans_village(3)()
    end, 600)
ajouter("vue mairie : les tableaux (chateau, fete, galerie sans fin)", function() return placer(0, 0, 1200, 0x8000, ACT_IDLE) end, nil, 60)
ajouter("village : mairie -> dehors", porte_noeud(0x0A), dans_village(1), 600)
ajouter("village : porte des egouts", function() return placer(2300, 0, 5700, 0x4000, ACT_IDLE) end, function()
        if dans_village(1)() and timer == 30 then local o = trouver_porte(0x0D); if o then aller_vers(o) end end
        return dans_village(4)()
    end, 600)
ajouter("village : citerne pleine, le courant repousse Mario", function() return placer(0, -2000, -7750, 0, ACT_WATER_IDLE) end,
    function() return dans_village(4)() and gMarioStates[0].pos.y > -1350 end, 300)
ajouter("village : attaque au sol sur la vanne -> l'eau baisse", function()
        placer(3200, -420, -2950, 0, ACT_FREEFALL)
        set_mario_action(gMarioStates[0], ACT_GROUND_POUND, 0)
        return true
    end, function()
        local e = objets_modele(OBJ_LIST_DEFAULT, "eau_citerne_geo")[1]
        return e ~= nil and e.oPosY <= -2440
    end, 900)
etoile_village("de la citerne (egouts)", 0, -2260, -7750, COURSE_PSS, 4)
ajouter("village : citerne videe, la derniere marche est juste au-dessus de l'eau", function() return true end, function()
        local y = find_floor_height(1600, -2300, -9250)
        return math.abs(y + 2420) < 5
    end, 30)
ajouter("village : egouts -> dehors", porte_noeud(0x0A), dans_village(1), 600)
ajouter("village : Start > Quitter le niveau (vers le chateau) -> debut du village", function()
        placer(2000, 0, 0, 0, ACT_IDLE)
        initiate_warp(6, 1, 0x1F, WARP_ARG_EXIT_COURSE); fade_into_special_warp(0, 0); return true end, function()
        local m = gMarioStates[0]
        return dans_village(1)() and timer > 40 and math.abs(m.pos.z - 7000) < 400 and math.abs(m.pos.x) < 400
    end, 600)
ajouter("village : 100 pieces -> etoile", function() gMarioStates[0].numCoins = 100; return true end,
    prendre_etoile_village(COURSE_COTMC, 6), 600)
ajouter("village : 12 etoiles comptees", function() return true end,
    function() return compter_bits(ETOILES_DU_VILLAGE) == 12 end, 30)
ajouter("village : la porte du sud ramene a la Grand-Route", function() return placer(0, 0, 7400, 0, ACT_WALKING) end, function()
        local m = gMarioStates[0]
        if dans_village(1)() then m.faceAngle.y = 0; if m.action ~= ACT_WALKING then set_mario_action(m, ACT_WALKING, 0) end; m.forwardVel = 20 end
        return dans_route(1)() and math.abs(m.pos.z + 20400) < 600
    end, 600)
-- Les tableaux de la mairie : le château, la Fête Foraine (niveau 60), la Galerie sans fin (niveau 61).
-- Les étoiles du carnet (mod_storage du mod) ne se lisent pas d'ici : on regarde le compteur d'étoiles
-- de Mario (sauvegarde + carnet), qui doit monter de 1.
local function dans_fete() return dans(LEVEL_FETE, 1)() end
local function dans_galerie(zone) return dans(LEVEL_LABYRINTHE, zone) end
local ETOILES_DE_LA_FETE = { { COURSE_VCUTM, 0x70 }, { COURSE_WMOTR, 0x50 }, { COURSE_TOTWC, 0x20 } }
local compteurAvant = 0
local function retenir_compteur() compteurAvant = gMarioStates[0].numStars; return true end
local function aller_etoile_apparue()
    fermer_bulle()
    for _, b in ipairs({ id_bhvSpawnedStarNoLevelExit, id_bhvStarSpawnCoordinates }) do
        local e = obj_get_first_with_behavior_id(b)
        -- (pas pendant la danse : une étoile avec sortie y mène Mario hors du niveau)
        if e ~= nil and e.oTimer > 70 and danse_finie() then placer(e.oPosX, e.oPosY, e.oPosZ, 0, ACT_FREEFALL) end
    end
end
local function prendre_etoile_carnet(niveau)
    return function()
        aller_etoile_apparue()
        return gMarioStates[0].numStars == compteurAvant + 1 and niv() == niveau and danse_finie()
    end
end
-- La Galerie est un vrai niveau : une étoile fait ressortir devant son tableau de la mairie
local function devant_tableau_galerie()
    local m = gMarioStates[0]
    return dans_village(3)() and math.abs(m.pos.x - 1300) < 500 and math.abs(m.pos.z + 700) < 300
end
local function prendre_etoile_galerie()
    aller_etoile_apparue()
    fermer_bulle()
    return gMarioStates[0].numStars == compteurAvant + 1 and devant_tableau_galerie()
end
local function retour_galerie(zone, quoi)
    ajouter("galerie : (on y retourne) " .. quoi, function() pousser = nil; warp_to_warpnode(LEVEL_LABYRINTHE, zone, 0, 0x0A); return true end,
        function() return dans_galerie(zone)() and timer > 30 end, 600)
end
local function etoile_galerie(nom, zone, x, y, z)
    ajouter("galerie : etoile " .. nom .. " -> devant le tableau de la mairie", function() retenir_compteur(); return placer(x, y, z, 0, ACT_FREEFALL) end,
        prendre_etoile_galerie, 600)
    retour_galerie(zone, "apres l'etoile " .. nom)
end
local function sauter_dans(nom, x, y, z, niveau, zone, action)
    ajouter(nom, function() pousser = nil; return placer(x, y, z, 0, action or ACT_FREEFALL) end, dans(niveau, zone), 400)
end
local function pinceau(nom, zone, x, y, z)
    ajouter("galerie : pinceau " .. nom, function() return placer(x, y, z, 0, ACT_FREEFALL) end,
        function() return dans_galerie(zone)() and timer > 20 and #objets_modele(OBJ_LIST_DEFAULT, "pinceau_geo") == 0 end, 200)
end
local function plateforme_porte(nom_modele, liste, hauteur)
    return function()
        local o = objets_modele(liste or OBJ_LIST_SURFACE, nom_modele)[1]
        if o == nil then return false end
        placer(o.oPosX + o.oVelX * 2, o.oPosY + (hauteur or 60), o.oPosZ + o.oVelZ * 2, 0, ACT_FREEFALL)
        return true
    end
end

-- La Fête Foraine : les positions viennent de donnees_fete.lua (FETE_DONNEES, concaténé avant ce fichier).
-- Chaque étoile ramène à la mairie, devant le tableau de la Fête : on y retourne après chacune.
local DF = FETE_DONNEES
local function devant_tableau_fete()
    local m = gMarioStates[0]
    return dans_village(3)() and math.abs(m.pos.x + 1300) < 500 and math.abs(m.pos.z - 700) < 300
end
local function etoile_fete_sortie(cours, bit)
    return function()
        fermer_bulle()
        return bit_etoile(cours, bit)() and devant_tableau_fete()
    end
end
local function retour_fete(quoi)
    ajouter("fete : (on retourne dans la fete) " .. quoi, function() pousser = nil; warp_to_warpnode(LEVEL_FETE, 1, 0, 0x0A); return true end,
        function() return dans_fete() and timer > 30 end, 600)
end
-- Une étoile qui apparaît (marteau, tape-taupe, canon) doit s'envoler vers sa place (DF.etoiles[idx])
local etoileVue = false
local function etoile_vole_vers(idx)
    local e = obj_get_first_with_behavior_id(id_bhvStarSpawnCoordinates)
    local c = DF.etoiles[idx]
    if e ~= nil and math.abs(e.oHomeX - c[1]) < 60 and math.abs(e.oHomeY - c[2]) < 60 and math.abs(e.oHomeZ - c[3]) < 60 then
        if not etoileVue then log(string.format("  (l'etoile %d vole vers %d %d %d)", idx, c[1], c[2], c[3])) end
        etoileVue = true
    end
    return etoileVue
end
local function dans_chapiteau() return dans(LEVEL_FETE, 2)() end
local function etoile_fete(nom, idx, cours, bit)
    local e = DF.etoiles[idx]
    ajouter("fete : etoile " .. nom .. " -> retour a la mairie", function() return placer(e[1], e[2], e[3], 0, ACT_FREEFALL) end,
        etoile_fete_sortie(cours, bit), 600)
end

ajouter("tableaux : on efface les etoiles de la fete", function()
        local f = get_current_save_file_num() - 1
        for _, c in ipairs(ETOILES_DE_LA_FETE) do save_file_remove_star_flags(f, c[1] - 1, c[2]) end
        pousser, etoilesForcees = nil, nil
        warp_to_warpnode(LEVEL_VILLAGE, 3, 0, 0x0C)
        return true
    end, function() return compter_bits(ETOILES_DE_LA_FETE) == 0 and dans_village(3)() and math.abs(gMarioStates[0].pos.x + 1300) < 200 end, 600)
sauter_dans("tableaux : la mairie, tableau de la Fete Foraine", -1740, 400, 700, LEVEL_FETE, 1)
ajouter("fete : la grande roue et ses 8 nacelles, le manege et ses 8 chevaux, le wagon", function() return true end, function()
        return #objets_modele(OBJ_LIST_SURFACE, "nacelle_geo") == 8 and #objets_modele(OBJ_LIST_SURFACE, "cheval_bois_geo") == 8
            and #objets_modele(OBJ_LIST_SURFACE, "manege_geo") == 1 and #objets_modele(OBJ_LIST_SURFACE, "wagon_geo") == 1
            and #objets_modele(OBJ_LIST_DEFAULT, "taupe_geo") == 9
    end, 120)
-- Le robot suit les allées : de l'entrée à la place du kiosque, puis l'allée des jeux jusqu'au chapiteau
ajouter("fete : robot sur la promenade et l'allee des jeux", lancer_parcours("allees de la fete", {
        { 0, 7300 }, { -500, 5700 }, { -650, 4500 }, { -300, 3400 }, { -900, 2500 }, { -1100, 600 }, { 0, -350 },
        { 350, -1600 }, { 0, -2900 }, { -200, -4200 }, { 0, -4700 } }), parcours_fini, 2500)
ajouter("fete : robot vers la roue, le manege et le palais", lancer_parcours("branches de la fete", {
        { -1300, 300 }, { -2300, -500 }, { -3200, -1500 }, { -3900, -2400 }, { -2300, -500 }, { -1000, 100 },
        { 1200, 300 }, { 2200, -600 }, { 2900, -1500 }, { 2200, -600 }, { 1000, 2600 }, { -1500, 2000 }, { -2100, 2700 },
        { -2500, 3400 } }), parcours_fini, 3000)
ajouter("fete : une nacelle de la grande roue emporte Mario", plateforme_porte("nacelle_geo"), function()
        local m = gMarioStates[0]
        local p = m.marioObj.platform
        return timer > 150 and p ~= nil and obj_has_model_extended(p, smlua_model_util_get_id("nacelle_geo")) ~= 0
    end, 300)
ajouter("fete : un cheval de bois emporte Mario", plateforme_porte("cheval_bois_geo"), function()
        local m = gMarioStates[0]
        local p = m.marioObj.platform
        return timer > 90 and p ~= nil and obj_has_model_extended(p, smlua_model_util_get_id("cheval_bois_geo")) ~= 0
    end, 300)
ajouter("fete : plus d'etoile posee au sommet de la roue, ni sur le manege, ni au grand huit", function() return true end, function()
        local n = 0
        local o = obj_get_first_with_behavior_id(id_bhvStar)
        while o ~= nil do n = n + 1; o = obj_get_next_with_same_behavior_id(o) end
        return n == 1          -- (seulement celle du palais des glaces)
    end, 60)
ajouter("fete : marteau de force, petite chute : pas de cloche", function()
        local c = DF.marteau.coussin
        placer(c[1], 500, c[3], 0, ACT_FREEFALL)
        set_mario_action(gMarioStates[0], ACT_GROUND_POUND, 0)
        return true
    end, function()
        return timer > 150 and obj_get_first_with_behavior_id(id_bhvSpawnedStarNoLevelExit) == nil
            and obj_get_first_with_behavior_id(id_bhvStarSpawnCoordinates) == nil
    end, 300)
ajouter("fete : Mario grimpe au mat de la tour du forain", function()
        pousser = { haut = true }
        local t = DF.marteau.tour
        return placer(t[2] + 60, 300, (t[3] + t[4]) / 2, 0xC000, ACT_FREEFALL)
    end, function()
        local m = gMarioStates[0]
        if m.action == ACT_TOP_OF_POLE then pousser = nil end
        return m.action == ACT_TOP_OF_POLE and m.pos.y > DF.marteau.tour[5]
    end, 900)
ajouter("fete : marteau de force du haut de la tour -> la cloche sonne, l'etoile vole au grand huit, retour a la mairie", function()
        pousser, etoileVue = nil, false
        local c = DF.marteau.coussin
        placer(c[1], DF.marteau.tour[5] + 150, c[3], 0, ACT_FREEFALL)
        set_mario_action(gMarioStates[0], ACT_GROUND_POUND, 0)
        return true
    end, function()
        if not etoile_vole_vers(2) then return false end
        aller_etoile_apparue(); return etoile_fete_sortie(COURSE_VCUTM, 6)()
    end, 900)
retour_fete("pour le tape-taupe")
ajouter("fete : tape-taupe, 15 taupes en 45 s -> l'etoile vole au sommet de la roue, retour a la mairie", function()
        etoileVue = false
        local b = DF.taupes.bouton
        placer(b[1], 400, b[3], 0, ACT_FREEFALL)
        set_mario_action(gMarioStates[0], ACT_GROUND_POUND, 0)
        return true
    end, function()
        if dans_fete() and timer > 40 and timer % 6 == 0 and obj_get_first_with_behavior_id(id_bhvSpawnedStarNoLevelExit) == nil
            and obj_get_first_with_behavior_id(id_bhvStarSpawnCoordinates) == nil then
            for _, o in ipairs(objets_modele(OBJ_LIST_DEFAULT, "taupe_geo")) do
                if o.oPosY > 360 then placer(o.oPosX, 520, o.oPosZ, 0, ACT_FREEFALL) break end
            end
        end
        if etoile_vole_vers(3) then aller_etoile_apparue() end
        return etoileVue and etoile_fete_sortie(COURSE_WMOTR, 4)()
    end, 1800)
retour_fete("pour les montagnes russes")
ajouter("fete : montagnes russes, le wagon part avec Mario et monte tout en haut", plateforme_porte("wagon_geo"), function()
        local m = gMarioStates[0]
        local p = m.marioObj.platform
        return m.pos.y > 2600 and p ~= nil and obj_has_model_extended(p, smlua_model_util_get_id("wagon_geo")) ~= 0
    end, 1500)
retour_fete("pour le secret du manege")
ajouter("fete : attaque au sol sur la boule doree du manege -> l'etoile tombe sur le plateau, retour a la mairie", function()
        pousser, etoileVue = nil, false
        local c = DF.manege.centre
        placer(c[1], c[2] + 2300, c[3], 0, ACT_FREEFALL)
        set_mario_action(gMarioStates[0], ACT_GROUND_POUND, 0)
        return true
    end, function()
        if etoile_vole_vers(1) then aller_etoile_apparue() end
        return etoileVue and etoile_fete_sortie(COURSE_VCUTM, 5)()
    end, 900)
retour_fete("pour le palais des glaces")
etoile_fete("du palais des glaces", 5, COURSE_WMOTR, 6)
retour_fete("pour le chapiteau")
ajouter("fete : on entre dans le chapiteau en passant le rideau", function()
        local r = DF.rideau
        pousser = { yaw = 0x8000 }
        gMarioStates[0].numCoins = 37
        return placer(r[1], 0, r[2] + 400, 0x8000, ACT_WALKING)
    end, function() if dans_chapiteau() then pousser = nil end; return dans_chapiteau() and timer > 30 end, 600)
ajouter("chapiteau : les pieces sont gardees en entrant (meme niveau)", function() return true end,
    function() return gMarioStates[0].numCoins >= 37 end, 30)
ajouter("chapiteau : 3 trapezes et leurs cordes, le canon et son fut, 24 flammes", function() return true end, function()
        local f = obj_get_first_with_behavior_id(id_bhvCannonBarrel)
        local n = 0
        local o = obj_get_first_with_behavior_id(id_bhvFlame)
        while o ~= nil do n = n + 1; o = obj_get_next_with_same_behavior_id(o) end
        return #objets_modele(OBJ_LIST_SURFACE, "trapeze_geo") == 3 and #objets_modele(OBJ_LIST_DEFAULT, "trapeze_cordes_geo") == 3
            and obj_get_first_with_behavior_id(id_bhvCannon) ~= nil and f ~= nil
            and obj_has_model_extended(f, E_MODEL_CANNON_BARREL) ~= 0 and n == 24
    end, 120)
local function trapezes_bougent()
    for _, o in ipairs(objets_modele(OBJ_LIST_SURFACE, "trapeze_geo")) do
        if math.abs(o.oVelX) > 0.5 then return true end
    end
    return false
end
local trapezesOntBouge = false
ajouter("chapiteau : avant l'homme-canon, les trapezes pendent immobiles", function() trapezesOntBouge = false; return true end,
    function()
        if trapezesOntBouge or trapezes_bougent() then trapezesOntBouge = true end
        return timer > 150 and not trapezesOntBouge
    end, 200)
ajouter("chapiteau : Mario saute dans le canon", function()
        local c = DF.canon.pos
        return placer(c[1], c[2] + 300, c[3], 0, ACT_FREEFALL)
    end, function() return gMarioStates[0].action == ACT_IN_CANNON end, 300)
ajouter("chapiteau : un tir mal vise (droit devant) -> les trapezes restent immobiles", function() return true end, function()
        local m = gMarioStates[0]
        if m.action == ACT_IN_CANNON and m.actionState == 2 and pousser == nil then
            m.faceAngle.x = 0x0800
            pousser = { a = 1 }
        end
        if trapezes_bougent() then trapezesOntBouge = true end
        return timer > 200 and m.action ~= ACT_SHOT_FROM_CANNON and m.action ~= ACT_IN_CANNON and not trapezesOntBouge
            and obj_get_first_with_behavior_id(id_bhvStarSpawnCoordinates) == nil
    end, 400)
ajouter("chapiteau : tir parfait dans les 3 cerceaux -> pas d'etoile, mais les trapezes se balancent", function()
        pousser = nil
        local c = DF.canon.pos
        return placer(c[1], c[2] + 300, c[3], 0, ACT_FREEFALL)
    end, function()
        local m = gMarioStates[0]
        if m.action == ACT_IN_CANNON and m.actionState == 2 and pousser == nil then
            local sol = DF.canon.solution
            m.faceAngle.x = sol[1]
            m.marioObj.oMarioCannonInputYaw = ((sol[2] - m.marioObj.oMarioCannonObjectYaw + 0x8000) & 0xFFFF) - 0x8000
            pousser = { a = 1 }
        end
        return pousser ~= nil and timer > 250 and trapezes_bougent() and dans_chapiteau()
            and obj_get_first_with_behavior_id(id_bhvStarSpawnCoordinates) == nil
    end, 900)
ajouter("chapiteau : Mario grimpe au poteau du mat", function()
        pousser = { haut = true }
        return placer(-2700, 300, -850, 0x8000, ACT_FREEFALL)
    end, function()
        local m = gMarioStates[0]
        if m.action == ACT_TOP_OF_POLE then pousser = nil end
        return m.action == ACT_TOP_OF_POLE and m.pos.y > 2400
    end, 900)
ajouter("chapiteau : un trapeze emporte Mario", plateforme_porte("trapeze_geo", nil, 10), function()
        local m = gMarioStates[0]
        local p = m.marioObj.platform
        if TRACE_TRAPEZE and timer % 5 == 0 then
            local o = objets_modele(OBJ_LIST_SURFACE, "trapeze_geo")[1]
            log(string.format("    trap t=%d M=%d %d %d act=0x%X sol=%d plat=%s  T=%d %d %d", timer, math.floor(m.pos.x), math.floor(m.pos.y),
                math.floor(m.pos.z), m.action, math.floor(m.floorHeight), tostring(p ~= nil), math.floor(o.oPosX), math.floor(o.oPosY), math.floor(o.oPosZ)))
        end
        return timer > 120 and p ~= nil and obj_has_model_extended(p, smlua_model_util_get_id("trapeze_geo")) ~= 0
    end, 300)
local santeAvant = 0
ajouter("chapiteau : chute dans le filet, de haut -> rebond, sans se faire mal", function()
        pousser = nil
        santeAvant = gMarioStates[0].health
        return placer(-800, 2300, -800, 0, ACT_FREEFALL)
    end, function()
        local m = gMarioStates[0]
        return timer > 40 and m.vel.y > 0 and m.pos.y > DF.filet[5] + 50 and m.health >= santeAvant
    end, 300)
ajouter("chapiteau : le rebond du filet ne mene pas aux trapezes", function() return true end, function()
        local m = gMarioStates[0]
        if m.pos.y > 2000 then log("  ERREUR : le filet renvoie trop haut") end
        return timer > 90 and m.pos.y < 1600
    end, 200)
etoile_fete("du grand numero de trapeze (tout en haut)", 0, COURSE_VCUTM, 4)
ajouter("fete : (on retourne dans le chapiteau) pour la sortie", function() pousser = nil; warp_to_warpnode(LEVEL_FETE, 2, 0, 0x0A); return true end,
    function() return dans_chapiteau() and timer > 30 end, 600)
ajouter("chapiteau : on ressort par le rideau du sud -> devant le chapiteau", function()
        pousser = { yaw = 0 }
        local s = DF.sortie_chapiteau
        return placer(s[1], 0, s[2] - 500, 0, ACT_WALKING)
    end, function()
        local m = gMarioStates[0]
        local r = DF.rideau
        if dans_fete() then pousser = nil end
        return dans_fete() and timer > 30 and math.abs(m.pos.x - r[1]) < 300 and m.pos.z > r[2] + 200 and m.pos.z < r[2] + 800
    end, 600)
retour_fete("pour le trampoline et les pieces rouges")
ajouter("fete : le trampoline fait rebondir Mario", function()
        local t = DF.trampoline
        return placer(t[1], 300, t[3], 0, ACT_FREEFALL)
    end, function() return gMarioStates[0].pos.y > 700 end, 200)
ajouter("fete : 8 pieces rouges -> etoile, retour a la mairie", function() pousser = nil; suiteObjets = nil; return true end,
    ramasser(pieces_rouges, function() aller_etoile_apparue(); return etoile_fete_sortie(COURSE_TOTWC, 5)() end), 1500)
retour_fete("pour les 100 pieces")
ajouter("fete : 100 pieces -> etoile (carnet), on reste dans la fete", function() retenir_compteur(); gMarioStates[0].numCoins = 100; return true end,
    function()
        aller_etoile_apparue()
        fermer_bulle()
        return gMarioStates[0].numStars == compteurAvant + 1 and niv() == LEVEL_FETE and timer > 200
    end, 900)
ajouter("fete : 6 etoiles dans la sauvegarde (+ celle des 100 pieces, au carnet)", function() return true end,
    function() return compter_bits(ETOILES_DE_LA_FETE) == 6 end, 30)
retour_fete("pour la porte")
ajouter("fete : la grande porte du sud est fermee (on ne sort pas a pied)", function() return placer(0, 0, 7500, 0, ACT_WALKING) end, function()
        local m = gMarioStates[0]
        if not dans_fete() then return false end
        m.faceAngle.y = 0; if m.action ~= ACT_WALKING then set_mario_action(m, ACT_WALKING, 0) end; m.forwardVel = 20
        return timer > 150 and m.pos.z < 7990 and m.pos.z > 7700
    end, 300)
ajouter("fete : Start > Quitter le niveau -> devant le tableau de la Fete", function()
        level_trigger_warp(gMarioStates[0], WARP_OP_EXIT); return true end, function() return devant_tableau_fete() and timer > 120 end, 600)
-- Sauter vite dans un tableau : Mario ne doit pas rebondir contre le mur avant d'y entrer.
chocsMur = 0
hook_event(HOOK_ON_SET_MARIO_ACTION, function(m)
    if m.playerIndex == 0 and (m.action == ACT_AIR_HIT_WALL or m.action == ACT_BACKWARD_AIR_KB or m.action == ACT_SOFT_BONK) then
        chocsMur = chocsMur + 1
    end
end)
ajouter("tableaux : saut rapide dans le tableau de la Fete, sans se cogner", function()
        local m = gMarioStates[0]
        chocsMur = 0
        placer(-1450, 0, 700, 0xC000, ACT_IDLE)
        m.forwardVel = 32
        set_mario_action(m, ACT_JUMP, 0)
        pousser = { yaw = 0xC000, tenirA = 20 }     -- comme un joueur : stick vers le tableau, A tenu
        return true
    end, function()
        if dans_fete() then pousser = nil end
        return dans_fete() and timer > 20 and chocsMur == 0
    end, 400)
ajouter("tableaux : (retour a la mairie)", function() warp_to_warpnode(LEVEL_VILLAGE, 3, 0, 0x0C); return true end,
    function() return dans_village(3)() end, 600)
sauter_dans("tableaux : le tableau du chateau mene au Salon des Voyageurs", -1740, 400, -700, LEVEL_ANNEXES, 2)
ajouter("tableaux : le salon s'ouvre sur le chateau", porte_noeud(0x0A), dans(LEVEL_CASTLE, 2), 600)
ajouter("tableaux : retour a la mairie, devant la Galerie sans fin", function() warp_to_warpnode(LEVEL_VILLAGE, 3, 0, 0x0D); return true end,
    function() return dans_village(3)() and math.abs(gMarioStates[0].pos.x - 1300) < 200 end, 600)
sauter_dans("tableaux : la mairie, tableau de la Galerie sans fin", 1740, 400, -700, LEVEL_LABYRINTHE, 1)
ajouter("galerie : le Vestibule mene au Vestibule (mise en abyme)", function() return placer(-1540, 400, 0, 0, ACT_FREEFALL) end,
    function() return dans_galerie(1)() and timer > 40 and gMarioStates[0].pos.z > 1200 end, 400)
ajouter("galerie : Start > Quitter le niveau -> devant le tableau de la Galerie", function()
        initiate_warp(6, 1, 0x1F, WARP_ARG_EXIT_COURSE); fade_into_special_warp(0, 0); return true end, function()
        local m = gMarioStates[0]
        return devant_tableau_galerie() and m.health > 0x100 and timer > 120
    end, 600)
sauter_dans("tableaux : retour dans la Galerie sans fin", 1740, 400, -700, LEVEL_LABYRINTHE, 1)
ajouter("galerie : (41 pieces)", function() gMarioStates[0].numCoins = 41; return true end, function() return true end, 10)
sauter_dans("galerie : vestibule -> la Marine", -1000, 400, -2140, LEVEL_LABYRINTHE, 2)
ajouter("galerie : les pieces sont gardees d'un tableau a l'autre", function() return true end,
    function() return gMarioStates[0].numCoins >= 41 end, 30)
ajouter("galerie : marine, le phare s'allume (attaque au sol) -> etoile au large", function()
        retenir_compteur()
        placer(600, 3400, -600, 0, ACT_FREEFALL)
        set_mario_action(gMarioStates[0], ACT_GROUND_POUND, 0)
        return true
    end, prendre_etoile_galerie, 900)
retour_galerie(2, "dans la Marine")
pinceau("de l'ilot de la Marine", 2, -5500, 640, -2500)
sauter_dans("galerie : marine, sous l'eau -> l'Atelier", -4000, -700, 2640, LEVEL_LABYRINTHE, 6, ACT_WATER_IDLE)
sauter_dans("galerie : atelier -> la Marine (le chevalet)", 2590, 900, 0, LEVEL_LABYRINTHE, 2)
sauter_dans("galerie : marine, en haut du phare -> la Nuit etoilee", 0, 3400, -1240, LEVEL_LABYRINTHE, 5)
ajouter("galerie : nuit, 3 ilots mobiles", function() return true end,
    function() return #objets_modele(OBJ_LIST_SURFACE, "ilot_nuit_geo") == 3 end, 120)
pinceau("sur la lune", 5, 2600, 1740, -5500)
local viesAvant = 0
ajouter("galerie : nuit, tomber dans le vide tue (une vie en moins) -> devant le tableau de la mairie", function()
        gMarioStates[0].numLives = 6          -- (le testeur remonte les vies à 4 au moins)
        viesAvant = 6
        return placer(6000, -1000, 0, 0, ACT_FREEFALL)
    end, function()
        local m = gMarioStates[0]
        return devant_tableau_galerie() and m.numLives == viesAvant - 1 and timer > 60
    end, 900)
retour_galerie(1, "dans le Vestibule")
sauter_dans("galerie : vestibule -> les Dunes", 0, 400, -2140, LEVEL_LABYRINTHE, 3)
pinceau("au sommet de la pyramide", 3, 0, 2040, -2000)
ajouter("galerie : dunes, attaque au sol sur le tableau couche -> la Crypte", function()
        placer(0, 400, -5600, 0, ACT_FREEFALL)
        set_mario_action(gMarioStates[0], ACT_GROUND_POUND, 0)
        return true
    end, dans_galerie(8), 600)
etoile_galerie("du sarcophage (crypte)", 8, 0, 550, -4600)
sauter_dans("galerie : crypte -> les Dunes", 0, 400, 840, LEVEL_LABYRINTHE, 3)
ajouter("galerie : dunes, Mario grimpe le mat de l'obelisque jusqu'en haut", function()
        pousser = { haut = true }; return placer(4200, 300, -750, 0x8000, ACT_FREEFALL) end,
    function() local m = gMarioStates[0]; return m.action == ACT_TOP_OF_POLE and m.pos.y > 2300 end, 900)
sauter_dans("galerie : dunes, sur l'obelisque -> la Marine", 4200, 2700, -1360, LEVEL_LABYRINTHE, 2)
sauter_dans("galerie : marine, le rocher de la plage -> le Vestibule", 1600, 400, 1160, LEVEL_LABYRINTHE, 1)
sauter_dans("galerie : vestibule -> les Dunes (encore)", 0, 400, -2140, LEVEL_LABYRINTHE, 3)
sauter_dans("galerie : dunes, la chambre de la pyramide -> les Cimes", 0, 300, -2840, LEVEL_LABYRINTHE, 4)
pinceau("de l'ilot du lac gele", 4, 3800, 340, -4000)
ajouter("galerie : cimes, saut dans le tableau du plafond (grotte) -> la Nuit", function()
        placer(-4100, 300, 1100, 0, ACT_JUMP)
        gMarioStates[0].vel.y = 30
        return true
    end, dans_galerie(5), 400)
sauter_dans("galerie : nuit, tout au bout -> l'Atelier", 0, 1900, -8180, LEVEL_LABYRINTHE, 6)
ajouter("galerie : atelier, le manche du pinceau geant s'attrape (mat)", function()
        return placer(3050, 900, -2750 + 60, 0x8000, ACT_FREEFALL) end, function()
        return dans_galerie(6)() and (gMarioStates[0].action & ACT_FLAG_ON_POLE) ~= 0 end, 200)
pinceau("en haut de la bibliotheque", 6, 1700, 2300, -2900)
ajouter("galerie : atelier, 8 pieces rouges -> etoile", function() retenir_compteur(); suiteObjets = nil; return true end,
    ramasser(pieces_rouges, prendre_etoile_galerie), 1200)
retour_galerie(6, "dans l'Atelier")
ajouter("galerie : atelier, le tableau minuscule ne s'ouvre pas en marchant", function() return placer(2200, 0, 3130, 0, ACT_WALKING) end,
    function()
        local m = gMarioStates[0]
        m.faceAngle.y = 0; m.forwardVel = 10
        return timer > 60 and dans_galerie(6)()
    end, 120)
sauter_dans("galerie : atelier, le tableau minuscule en rampant -> le Chef-d'oeuvre", 2200, 0, 3140, LEVEL_LABYRINTHE, 7, ACT_CRAWLING)
ajouter("galerie : chef-d'oeuvre, 5 cadres mobiles", function() return true end,
    function() return #objets_modele(OBJ_LIST_SURFACE, "cadre_dore_geo") == 5 end, 120)
etoile_galerie("du Chef-d'oeuvre", 7, 0, 450, -5800)
sauter_dans("galerie : chef-d'oeuvre -> le Vestibule", 0, 400, -6340, LEVEL_LABYRINTHE, 1)
local toileVue = false
ajouter("galerie : vestibule, les 5 pinceaux ont peint la toile -> etoile", function() toileVue = false; retenir_compteur(); return true end, function()
        if #objets_modele(OBJ_LIST_DEFAULT, "toile_peinte_geo") == 1 then toileVue = true end
        return toileVue and prendre_etoile_galerie()
    end, 900)
retour_galerie(1, "dans le Vestibule")
sauter_dans("galerie : la toile peinte mene au Chef-d'oeuvre", 1540, 600, 0, LEVEL_LABYRINTHE, 7)
sauter_dans("galerie : chef-d'oeuvre -> le Vestibule (encore)", 0, 400, -6340, LEVEL_LABYRINTHE, 1)
retour_galerie(4, "dans les Cimes")
etoile_galerie("du sommet du rocher givre (cimes)", 4, 2750, 1500, 3100)
ajouter("galerie : 100 pieces -> etoile (carnet), on reste dans la galerie", function() retenir_compteur(); gMarioStates[0].numCoins = 100; return true end,
    function()
        aller_etoile_apparue()
        fermer_bulle()
        return gMarioStates[0].numStars == compteurAvant + 1 and niv() == LEVEL_LABYRINTHE and timer > 200
    end, 900)
retour_galerie(1, "pour en ressortir")
ajouter("galerie : le tableau de la mairie ramene a Bourg-Champignon", function() return placer(0, 400, 2140, 0, ACT_FREEFALL) end,
    function() return dans_village(3)() and math.abs(gMarioStates[0].pos.x - 1300) < 300 end, 600)
ajouter("tableaux : 8 etoiles au carnet (compteur d'etoiles)", function() return true end, function()
        local f = get_current_save_file_num() - 1
        return gMarioStates[0].numStars == save_file_get_total_star_count(f, COURSE_MIN - 1, COURSE_MAX - 1) + 8
    end, 60)
-- Les tableaux du 1er étage du château : la Nuit étoilée et la Mer de nuages (voute_celeste.lua).
local function sur_modele(nom)
    return function()
        local p = gMarioStates[0].marioObj.platform
        return timer > 90 and p ~= nil and obj_has_model_extended(p, smlua_model_util_get_id(nom)) ~= 0
    end
end
local function devant_tableau(x, z, rayon)
    return function()
        local m = gMarioStates[0]
        return dans(LEVEL_CASTLE, 2)() and timer > 20 and math.abs(m.pos.x - x) < (rayon or 250) and math.abs(m.pos.z - z) < (rayon or 250)
    end
end
local function etoile_ciel(nom, niveau, x, y, z)
    ajouter(nom, function() pousser = nil; retenir_compteur(); return placer(x, y, z, 0, ACT_FREEFALL) end, prendre_etoile_carnet(niveau), 400)
end
local function quitter_ciel() initiate_warp(LEVEL_CASTLE, 1, 0x1F, WARP_ARG_EXIT_COURSE); fade_into_special_warp(0, 0); return true end
local function cle_presente()
    local o = obj_get_first(OBJ_LIST_LEVEL)
    while o ~= nil do
        if obj_has_model_extended(o, E_MODEL_BOWSER_KEY) ~= 0 then return true end
        o = obj_get_next(o)
    end
    return false
end
ajouter("ciel : le 1er etage du chateau", function() pousser = nil; warp_to_level(LEVEL_CASTLE, 2, 0); return true end,
    dans(LEVEL_CASTLE, 2), 600)
ajouter("ciel : on saute dans la nuit etoilee (mur de briques)", function() return placer(-400, 1450, 1587, 0xC000, ACT_FREEFALL) end,
    function() return dans(LEVEL_NUIT, 1)() and timer > 60 end, 400)
-- (CIEL_DONNEES : donnees_ciel.lua, concaténé avant ce fichier ; CielTests : exporté par voute_celeste.lua)
local DC = CIEL_DONNEES
local function ciel_mecanisme(b) return _G.CielTests.mecanisme(b) end
local function nuit_anneau_suivant() return _G.CielTests.anneau() end
local function rafale_en_cours() return _G.CielTests.rafale() end
local function bit_ciel(b) return function() return ciel_mecanisme(b) end end
local function etoile_niveau()
    return obj_get_first_with_behavior_id(id_bhvStar)
end
local lance = false
ajouter("nuit : 7 anneaux et la casquette ailee sur l'autel", function() return true end, function()
        return #objets_modele(OBJ_LIST_DEFAULT, "anneau_eteint_geo") + #objets_modele(OBJ_LIST_DEFAULT, "anneau_allume_geo") == 7
            and obj_get_first_with_behavior_id(id_bhvStar) == nil
    end, 60)
ajouter("nuit : sans la casquette ailee, le tremplin ne lance pas", function()
        local m = gMarioStates[0]
        m.flags = m.flags & ~MARIO_WING_CAP; m.capTimer = 0; lance = false
        return placer(0, 400, 0, 0, ACT_FREEFALL)
    end, function()
        local m = gMarioStates[0]
        if m.action == ACT_SHOT_FROM_CANNON or m.action == ACT_FLYING then lance = true end
        if au_sol() and timer > 20 and timer < 40 then set_mario_action(m, ACT_JUMP, 0) end
        return timer > 100 and au_sol() and not lance
    end, 200)
ajouter("nuit : la casquette ailee sur l'autel", function() return placer(DC.casquette[1], 500, DC.casquette[3], 0, ACT_FREEFALL) end,
    function() return gMarioStates[0].flags & MARIO_WING_CAP ~= 0 end, 200)
local hautTremplin = 0
ajouter("nuit : avec la casquette, le tremplin envoie Mario dans le ciel (pas trop haut)", function()
        hautTremplin = 0
        return placer(0, 400, 0, 0, ACT_FREEFALL)
    end, function()
        local m = gMarioStates[0]
        if au_sol() and timer > 20 then set_mario_action(m, ACT_JUMP, 0) end
        if m.action == ACT_SHOT_FROM_CANNON then hautTremplin = math.max(hautTremplin, m.pos.y) end
        -- au sommet, il passe en vol : assez haut pour le 1er anneau (1600), loin d'avant (6000)
        return m.action == ACT_FLYING and hautTremplin > 1800 and hautTremplin < 3200
    end, 300)
ajouter("nuit : vol jusqu'au 2e anneau", function() return true end, function()
        local k = nuit_anneau_suivant()
        if k <= 2 and timer % 4 == 0 then
            local a = DC.anneaux[k]
            placer(a.x, a.y - 60, a.z, 0, ACT_FLYING)
        end
        return k == 3
    end, 200)
ajouter("nuit : se poser eteint la constellation", function() return placer(-450, 400, 0, 0, ACT_FREEFALL) end,
    function() return au_sol() and nuit_anneau_suivant() == 1 end, 200)
ajouter("nuit : les 7 anneaux d'un seul vol allument la Couronne", function() return true end, function()
        local k = nuit_anneau_suivant()
        if k <= 7 and timer % 4 == 0 then
            local a = DC.anneaux[k]
            placer(a.x, a.y - 60, a.z, 0, ACT_FLYING)
        end
        return bit_ciel(2)() and #objets_modele(OBJ_LIST_DEFAULT, "anneau_allume_geo") == 7
    end, 300)
ajouter("nuit : l'etoile apparait sur le croissant de lune", function() return true end,
    function() return etoile_niveau() ~= nil end, 60)
etoile_ciel("nuit : etoile de la Couronne", LEVEL_NUIT, DC.etoiles_nuit[0][1], DC.etoiles_nuit[0][2], DC.etoiles_nuit[0][3])
ajouter("nuit : etoile enregistree (Bowser des tenebres n1)", function() return true end, bit_etoile(COURSE_BITS, 1), 30)
ajouter("nuit : Start > Quitter le niveau -> devant la nuit etoilee", quitter_ciel, devant_tableau(-290, 1587), 600)
ajouter("nuit : on y retourne, l'etoile deja prise est bleue", function() return placer(-400, 1450, 1587, 0xC000, ACT_FREEFALL) end,
    function()
        local e = etoile_niveau()
        return dans(LEVEL_NUIT, 1)() and timer > 30 and e ~= nil and obj_has_model_extended(e, E_MODEL_TRANSPARENT_STAR) ~= 0
    end, 400)
ajouter("nuit : (sortie)", quitter_ciel, devant_tableau(-290, 1587), 600)
-- La Mer de nuages : à gauche on rallume le soleil, à droite on réveille le vent ; les deux ouvrent
-- le courant d'air de la tour, qui mène au jardin des vents (l'étoile).
ajouter("ciel : on saute dans le tableau de nuages de gauche", function() return placer(-1535, 1550, 122, 0x9555, ACT_FREEFALL) end,
    function() return dans(LEVEL_NUAGES, 1)() and timer > 60 and math.abs(gMarioStates[0].pos.x + 3400) < 600 end, 400)
ajouter("nuages : par la gauche, l'arc-en-ciel, l'orage sur la tour, pas d'etoile", function() return true end, function()
        return #objets_modele(OBJ_LIST_SURFACE, "arc_en_ciel_geo") == 1 and #objets_modele(OBJ_LIST_SURFACE, "nuage_mobile_geo") == 3
            and #objets_modele(OBJ_LIST_SURFACE, "nuage_orage_geo") == 1 and #objets_modele(OBJ_LIST_SURFACE, "nuage_fondant_geo") == 4
            and etoile_niveau() == nil
    end, 60)
ajouter("nuages : l'arc-en-ciel mene a l'ile du couchant", function()
        pousser = { yaw = 0x8BCD }
        return placer(-3420, 260, 720, 0x8BCD, ACT_FREEFALL)
    end, function()
        local m = gMarioStates[0]
        return au_sol() and m.pos.y > 850 and math.abs(m.pos.x + 4150) < 700 and math.abs(m.pos.z + 2000) < 800
    end, 900)
ajouter("nuages : un nuage rose fond sous Mario", function()
        pousser = nil
        local f = DC.fondants[1]
        return placer(f[1], f[2] + 150, f[3], 0, ACT_FREEFALL)
    end, function()
        for _, o in ipairs(objets_modele(OBJ_LIST_SURFACE, "nuage_fondant_geo")) do
            -- (fondu : Mario commence à tomber ; on vérifie vite, avant qu'il ne tombe dans le vide)
            if o.oAction == 2 and dans(LEVEL_NUAGES, 1)() and not au_sol() then
                local b = DC.bouton_soleil          -- (le testeur attend 90 images : on rattrape Mario)
                return placer(b[1], b[2] + 200, b[3], 0, ACT_FREEFALL)
            end
        end
        return false
    end, 200)
ajouter("nuages : le soleil couchant ne se rallume pas en marchant sur le bouton", function()
        local b = DC.bouton_soleil
        return placer(b[1], b[2] + 200, b[3], 0, ACT_FREEFALL)
    end, function() return dans(LEVEL_NUAGES, 1)() and timer > 60 and au_sol() and not ciel_mecanisme(0) end, 200)
ajouter("nuages : une charge au sol rallume le soleil, l'orage se dissipe", function()
        local b = DC.bouton_soleil
        return placer(b[1], b[2] + 300, b[3], 0, ACT_GROUND_POUND)
    end, function()
        return bit_ciel(0)() and timer > 20 and #objets_modele(OBJ_LIST_SURFACE, "nuage_orage_geo") == 0
            and #objets_modele(OBJ_LIST_DEFAULT, "soleil_allume_geo") == 1
    end, 200)
ajouter("nuages : le vent dort encore, pas d'etoile", function() return true end,
    function() return dans(LEVEL_NUAGES, 1)() and not ciel_mecanisme(1) and etoile_niveau() == nil end, 30)
local vuMenu = false
local viesNuages = 0
ajouter("nuages : une chute ramene devant le tableau de gauche, sans menu de sauvegarde ni vie perdue", function()
        vuMenu = false
        gMarioStates[0].numLives = 6
        viesNuages = 6
        return placer(5000, -1000, 5000, 0, ACT_FREEFALL)   -- (plus bas, le vide mortel tuerait d'abord)
    end, function()
        local a = gMarioStates[0].action
        if a == ACT_EXIT_AIRBORNE or a == ACT_EXIT_LAND_SAVE_DIALOG or a == ACT_FALLING_EXIT_AIRBORNE then vuMenu = true end
        return devant_tableau(-1480, 218, 300)() and timer > 150 and not vuMenu and (a & ACT_FLAG_AIR) == 0
            and gMarioStates[0].numLives == viesNuages
    end, 600)
ajouter("ciel : on saute dans le tableau de nuages de droite", function() return placer(202, 1550, 122, 0x6AAB, ACT_FREEFALL) end,
    function() return dans(LEVEL_NUAGES, 1)() and timer > 60 and math.abs(gMarioStates[0].pos.x - 3400) < 600 end, 400)
ajouter("nuages : par la droite, 3 nuages-ascenseurs, le soleil reste allume", function() return true end, function()
        return #objets_modele(OBJ_LIST_SURFACE, "arc_en_ciel_geo") == 0 and #objets_modele(OBJ_LIST_SURFACE, "nuage_mobile_geo") == 6
            and #objets_modele(OBJ_LIST_SURFACE, "nuage_orage_geo") == 0 and #objets_modele(OBJ_LIST_DEFAULT, "soleil_allume_geo") == 1
    end, 60)
ajouter("nuages : un nuage-ascenseur emporte Mario", plateforme_porte("nuage_mobile_geo"), function()
        if not sur_modele("nuage_mobile_geo")() then return false end
        -- (rattrapé avant de tomber du nuage pendant la pause : une chute ferait sortir du niveau)
        local b = DC.bouton_vent
        placer(b[1], b[2] + 100, b[3], 0, ACT_FREEFALL)
        return true
    end, 300)
local xPont = 0
ajouter("nuages : sur le pont de l'est, une rafale pousse Mario", function()
        xPont = (DC.pont.x0 + DC.pont.x1) / 2
        return placer(xPont, DC.pont.y + 150, -4000, 0, ACT_FREEFALL)
    end, function()
        if timer > 20 and rafale_en_cours() and gMarioStates[0].pos.x < xPont - 40 then
            -- (à l'abri derrière un pilier : la rafale suivante le pousserait du pont pendant la pause entre deux étapes)
            return placer(xPont, DC.pont.y + 150, DC.pont.piliers[2], 0, ACT_FREEFALL)
        end
        return false
    end, 300)
ajouter("nuages : derriere un pilier, la rafale ne pousse pas", function()
        return placer(xPont, DC.pont.y + 150, DC.pont.piliers[2], 0, ACT_FREEFALL)
    end, function()
        local m = gMarioStates[0]
        if math.abs(m.pos.x - xPont) > 20 then return false end
        return timer > 130 and au_sol()
    end, 300)
ajouter("nuages : au bord du monde, un vent contraire ramene Mario (pas de mur)", function()
        return placer(DC.limite + 900, 3000, 0, 0x4000, ACT_FREEFALL)
    end, function()
        if timer > 30 and gMarioStates[0].pos.x < DC.limite + 500 then
            local b = DC.bouton_vent           -- (rattrapé avant de tomber dans le vide pendant la pause)
            return placer(b[1], b[2] + 200, b[3], 0, ACT_FREEFALL)
        end
        return false
    end, 120)
ajouter("nuages : une charge au sol sur l'autel du vent reveille le vent", function()
        local b = DC.bouton_vent
        return placer(b[1], b[2] + 300, b[3], 0, ACT_GROUND_POUND)
    end, function() return bit_ciel(1)() and timer > 20 end, 200)
ajouter("nuages : soleil + vent -> l'etoile apparait", function() return true end,
    function() return etoile_niveau() ~= nil end, 60)
ajouter("nuages : le courant d'air de la tour monte tres haut", function()
        return placer(DC.colonne.x, DC.colonne.y0 + 250, DC.colonne.z, 0, ACT_FREEFALL)
    end, function() return gMarioStates[0].pos.y > 3500 end, 400)
etoile_ciel("nuages : etoile du jardin des vents", LEVEL_NUAGES, DC.etoiles_nuages[0][1], DC.etoiles_nuages[0][2], DC.etoiles_nuages[0][3])
ajouter("nuages : etoile au carnet", function() return true end, function() return _G.CielTests.carnet() & (1 << 13) ~= 0 end, 30)
ajouter("nuages : Start > Quitter le niveau -> devant le tableau de droite", quitter_ciel, devant_tableau(147, 218), 600)
ajouter("ciel : le compteur compte les etoiles du carnet (9)", function() return true end, function()
        local f = get_current_save_file_num() - 1
        return gMarioStates[0].numStars == save_file_get_total_star_count(f, COURSE_MIN - 1, COURSE_MAX - 1) + 9
    end, 60)
-- La clé du 1er étage dans le Salon des Voyageurs, si on ne l'a pas encore.
ajouter("salon : sans la cle du 1er etage, elle attend dans le salon", function()
        save_file_clear_flags(SAVE_FLAG_HAVE_KEY_2 | SAVE_FLAG_UNLOCKED_UPSTAIRS_DOOR)
        warp_to_warpnode(LEVEL_ANNEXES, 2, 0, 0x0B); return true
    end, function() return dans(LEVEL_ANNEXES, 2)() and timer > 30 and cle_presente() end, 600)
ajouter("salon : Mario prend la cle", function() return placer(0, 100, -800, 0, ACT_FREEFALL) end, function()
        return timer > 10 and not cle_presente() and (save_file_get_flags() & SAVE_FLAG_HAVE_KEY_2) ~= 0
    end, 200)
ajouter("salon : avec la cle, plus de cle dans le salon", function() warp_to_level(LEVEL_CASTLE, 2, 0); return true end,
    dans(LEVEL_CASTLE, 2), 600)
ajouter("salon : (retour)", function() warp_to_warpnode(LEVEL_ANNEXES, 2, 0, 0x0B); return true end,
    function() return dans(LEVEL_ANNEXES, 2)() and timer > 90 and not cle_presente() end, 600)
-- Les Trois Époques (niveau 64, le 4e tableau de la mairie) : positions dans donnees_epoques.lua
-- (EPOQUES_DONNEES, concaténé avant ce fichier). Trois zones : 1 = le Chantier, 2 = l'Âge d'or (le
-- tableau y mène), 3 = les Ruines. Un sablier fait avancer le temps : 1 -> 2 -> 3 -> 1.
local DE = EPOQUES_DONNEES
local ET = function() return _G.EpoquesTests end
local CHANTIER, AGE_OR, RUINES = 1, 2, 3
local function devant_tableau_epoques()
    local m = gMarioStates[0]
    return dans_village(3)() and math.abs(m.pos.x - 1300) < 500 and math.abs(m.pos.z - 700) < 300
end
local function dans_epoques(zone) return dans(LEVEL_EPOQUES, zone) end
local function dist_xz(m, x, z) return math.sqrt((m.pos.x - x) ^ 2 + (m.pos.z - z) ^ 2) end
local function au_sol(m) return (m.action & ACT_FLAG_AIR) == 0 end
-- toutes les 25 images, Mario va sur la prochaine pièce rouge de la zone (la n-ième pas encore prise)
local function rouge_suivante(zone, deja)
    if timer % 25 ~= 1 then return end
    local k = 0
    for _, r in ipairs(DE.rouges) do
        if r[1] == zone then
            k = k + 1
            if k == ET().rouges() - deja + 1 then placer(r[2], r[3] + 20, r[4], 0, ACT_FREEFALL); return end
        end
    end
end
local function retour_epoques(quoi, zone)
    ajouter("epoques : (on y retourne) " .. quoi, function() pousser = nil; warp_to_warpnode(LEVEL_EPOQUES, zone, 0, 0x0A); return true end,
        function() return dans_epoques(zone)() and timer > 40 end, 600)
end
-- une attaque au sol sur le sablier k (numéros de 0 à 8) : le temps avance d'une époque, Mario arrive
-- au même endroit (debout, à la même hauteur), les pièces sont gardées
local function sablier(k, vers)
    ajouter(string.format("epoques : attaque au sol sur le sablier %d -> zone %d, pieces gardees", k, vers), function()
            local s = DE.sabliers[k + 1]
            gMarioStates[0].numCoins = 37
            return placer(s[1] + 60, s[2] + 250, s[3], 0, ACT_GROUND_POUND)
        end, function()
            local m, s = gMarioStates[0], DE.sabliers[k + 1]
            return dans_epoques(vers)() and timer > 45 and m.numCoins == 37 and dist_xz(m, s[1], s[3]) < 400
                and au_sol(m) and math.abs(m.pos.y - s[2]) < 30
        end, 400)
end
local function etoile_epoques(nom, x, y, z)
    ajouter("epoques : etoile " .. nom .. " -> devant le tableau de la mairie", function()
            retenir_compteur(); return placer(x, y, z, 0, ACT_FREEFALL) end, function()
            aller_etoile_apparue()
            return gMarioStates[0].numStars == compteurAvant + 1 and devant_tableau_epoques()
        end, 900)
end
local function etat(nom, f) ajouter("epoques : " .. nom, function() return true end, function() return timer > 20 and f() end, 150) end
local function pile_sur(nom, x, y, z, f)
    ajouter("epoques : " .. nom, function() return placer(x, y + 250, z, 0, ACT_GROUND_POUND) end,
        function() return timer > 10 and f() end, 200)
end

ajouter("epoques : (vers la mairie)", function() pousser = nil; ET().ouvrir(false); warp_to_warpnode(LEVEL_VILLAGE, 3, 0, 0x0E); return true end,
    function() return dans_village(3)() and timer > 40 end, 600)
ajouter("epoques : il manque des etoiles du mod, le tableau est voile (des morceaux)", function() return true end, function()
        local n, nb = ET().du_mod()
        log(string.format("  (etoiles du mod : %d / %d, morceaux du voile : %d)", n, nb, #objets_modele(OBJ_LIST_DEFAULT, "voile_tableau_geo")))
        -- 81 étoiles du mod, moins les 7 des Époques
        return nb == 79 and not ET().ouvert() and #objets_modele(OBJ_LIST_DEFAULT, "voile_tableau_geo") > 0
    end, 120)
ajouter("epoques : le tableau voile repousse Mario", function() return placer(1740, 400, 700, 0x4000, ACT_FREEFALL) end,
    function() return timer > 90 and dans_village(3)() and gMarioStates[0].pos.x < 1700 end, 200)
ajouter("epoques : ouvert (toutes les etoiles), plus de voile", function() ET().ouvrir(true); return placer(1200, 0, 700, 0x4000, ACT_IDLE) end,
    function() return timer > 20 and #objets_modele(OBJ_LIST_DEFAULT, "voile_tableau_geo") == 0 end, 120)
sauter_dans("epoques : saut dans le tableau ouvert -> l'age d'or", 1740, 400, 700, LEVEL_EPOQUES, AGE_OR)
etat("age d'or : 7 sabliers, la vanne fermee, le coffre ferme, pas d'arbre", function()
    return ET().sabliers() == 7 and ET().compter(3) == 1 and ET().compter(4) == 1 and ET().plateformes("jeune_arbre") == 0
        and not ET().fait(3) end)
pile_sur("attaque au sol sur la vanne -> l'eau coule dans la rigole", DE.vanne.x, DE.vanne.y, DE.vanne.z,
    function() return ET().fait(3) and #objets_modele(OBJ_LIST_DEFAULT, "rigole_eau_geo") == 1 end)
ajouter("epoques : le coffre ne s'ouvre pas sans la cle", function() return placer(DE.coffre[1] - 300, 0, DE.coffre[3], 0, ACT_IDLE) end,
    function() return timer > 40 and not ET().fait(5) end, 100)
sablier(2, RUINES)
etat("ruines : 6 sabliers, la graine d'or, la cle rouillee, ni arbre ni souche", function()
    return ET().sabliers() == 6 and ET().compter(1) == 1 and ET().compter(2) == 1
        and ET().plateformes("arbre_cent_ans") == 0 and ET().plateformes("souche") == 0 end)
ajouter("epoques : Mario prend la graine d'or", function() local g = DE.graine; return placer(g[1], g[2] + 100, g[3], 0, ACT_FREEFALL) end,
    function() return ET().fait(0) and ET().compter(1) == 0 end, 200)
ajouter("epoques : on descend dans le puits effondre, jusqu'a la cle", function()
        local p = DE.puits
        return placer((p.x0 + p.x1) / 2, -100, (p.z0 + p.z1) / 2, 0, ACT_FREEFALL) end,
    function() local m = gMarioStates[0]; return timer > 20 and au_sol(m) and m.pos.y < -200 end, 300)
ajouter("epoques : Mario prend la cle rouillee", function() local k = DE.cle; return placer(k[1], k[2] + 100, k[3], 0, ACT_FREEFALL) end,
    function() return ET().fait(4) and ET().compter(2) == 0 end, 200)
pile_sur("la dalle de la capsule (pas encore scellee) ne donne rien", DE.capsule.x, 0, DE.capsule.z,
    function() return timer > 60 and not ET().fait(6) end)
sablier(0, CHANTIER)
etat("chantier : 6 sabliers, la dalle de l'apprenti", function()
    return ET().sabliers() == 6 and #objets_modele(OBJ_LIST_SURFACE, "dalle_capsule_geo") == 1 end)
pile_sur("attaque au sol sur la parcelle -> la graine est plantee", DE.parcelle.x, 0, DE.parcelle.z,
    function() return ET().fait(1) and #objets_modele(OBJ_LIST_DEFAULT, "pousse_geo") == 1 end)
pile_sur("attaque au sol sur la dalle -> elle glisse sur le trou", DE.capsule.dalle_x, 40, DE.capsule.z, function()
        local d = objets_modele(OBJ_LIST_SURFACE, "dalle_capsule_geo")[1]
        return ET().fait(2) and d ~= nil and math.abs(d.oPosX - DE.capsule.x) < 5
    end)
sablier(6, AGE_OR)
etat("age d'or : le jeune arbre, arrose", function() return ET().plateformes("jeune_arbre") == 1 end)
ajouter("epoques : la cle rendue au tresorier -> le coffre s'ouvre, l'etoile", function()
        retenir_compteur(); return placer(DE.coffre[1] - 300, 0, DE.coffre[3], 0, ACT_IDLE) end, function()
        aller_etoile_apparue()
        return ET().fait(5) and gMarioStates[0].numStars == compteurAvant + 1 and devant_tableau_epoques()
    end, 900)
retour_epoques("pour l'arbre", AGE_OR)
sablier(7, RUINES)
etat("ruines : l'arbre de 150 ans a pousse, la fleur sur la bonne dalle", function()
    return ET().plateformes("arbre_cent_ans") == 1 and #objets_modele(OBJ_LIST_DEFAULT, "fleur_dalle_geo") == 1 end)
ajouter("epoques : on se pose sur une branche de l'arbre", function()
        local p = DE.arbre.plateformes[5]
        return placer(DE.parcelle.x + p[1], p[2] + 150, DE.parcelle.z + p[3], 0, ACT_FREEFALL)
    end, function()
        local m, p = gMarioStates[0], DE.arbre.plateformes[5]
        return timer > 40 and au_sol(m) and math.abs(m.pos.y - p[2]) < 40
    end, 200)
etoile_epoques("de l'arbre de 150 ans (ruines)", DE.etoiles[1][1], DE.etoiles[1][2] + 100, DE.etoiles[1][3])
retour_epoques("pour la capsule", RUINES)
ajouter("epoques : ruines, attaque au sol sur la bonne dalle -> l'etoile de la capsule", function()
        retenir_compteur()
        return placer(DE.capsule.x, 300, DE.capsule.z, 0, ACT_GROUND_POUND) end, function()
        aller_etoile_apparue()
        return ET().fait(6) and gMarioStates[0].numStars == compteurAvant + 1 and devant_tableau_epoques()
    end, 900)
-- les pièces rouges du jeu : 3 + 3 + 2, un seul compte ; l'étoile cachée du cadran ne sort qu'à 8
retour_epoques("pour les pieces rouges", CHANTIER)
ajouter("epoques : les 3 pieces rouges du chantier (pas d'etoile)", function() retenir_compteur(); return true end, function()
        rouge_suivante(CHANTIER, 0)
        return ET().rouges() == 3 and timer > 200 and obj_get_first_with_behavior_id(id_bhvStarSpawnCoordinates) == nil
            and gMarioStates[0].numStars == compteurAvant
    end, 600)
sablier(0, AGE_OR)
ajouter("epoques : les 3 pieces rouges de l'age d'or (le compte continue, toujours pas d'etoile)", function() return true end, function()
        rouge_suivante(AGE_OR, 3)
        return ET().rouges() == 6 and timer > 200 and gMarioStates[0].numStars == compteurAvant
    end, 600)
sablier(0, RUINES)
ajouter("epoques : les 2 pieces rouges des ruines -> l'etoile du jeu sort du cadran", function() return true end, function()
        if ET().rouges() < 8 then rouge_suivante(RUINES, 6) else aller_etoile_apparue() end
        return gMarioStates[0].numStars == compteurAvant + 1 and devant_tableau_epoques()
    end, 1200)
-- la tour : les échafaudages (chantier) -> le balcon et les gargouilles (âge d'or) -> les pierres (ruines)
retour_epoques("pour la tour", CHANTIER)
sablier(1, AGE_OR)
sablier(8, RUINES)
etoile_epoques("du sommet de la tour (ruines)", DE.etoiles[0][1], DE.etoiles[0][2] + 100, DE.etoiles[0][3])
-- le gouffre : chantier -> borne 1 -> âge d'or -> borne 2 -> ruines -> borne 3 -> chantier -> l'îlot
retour_epoques("pour le gouffre", CHANTIER)
sablier(3, AGE_OR)
sablier(4, RUINES)
sablier(5, CHANTIER)
etoile_epoques("de la traversee du gouffre (chantier)", DE.etoiles[4][1], DE.etoiles[4][2] + 100, DE.etoiles[4][3])
-- la grotte : la poche d'air (âge d'or) -> la corniche des ruines, au-dessus des stalagmites
retour_epoques("pour la grotte", AGE_OR)
sablier(2, RUINES)
retour_epoques("pour la chute", AGE_OR)
ajouter("epoques : une chute dans le gouffre tue -> devant le tableau, une vie en moins", function()
        gMarioStates[0].numLives = 6          -- (le testeur remonte les vies à 4 au moins)
        compteurAvant = 6
        return placer(4250, -2000, 4700, 0, ACT_FREEFALL)
    end, function()
        return devant_tableau_epoques() and timer > 60 and gMarioStates[0].numLives == compteurAvant - 1
    end, 900)
retour_epoques("pour les 100 pieces", AGE_OR)
ajouter("epoques : 100 pieces -> l'etoile, on reste dans le niveau", function()
        retenir_compteur(); gMarioStates[0].numCoins = 100; return true end, function()
        aller_etoile_apparue()
        return gMarioStates[0].numStars == compteurAvant + 1 and dans_epoques(AGE_OR)() and danse_finie()
    end, 900)
ajouter("epoques : les 7 etoiles au carnet (bits 16 a 22)", function() return true end,
    function() return (ET().carnet() >> 16) & 0x7F == 0x7F end, 30)
retour_epoques("pour quitter", AGE_OR)
ajouter("epoques : Start > Quitter le niveau -> devant le tableau", function()
        level_trigger_warp(gMarioStates[0], WARP_OP_EXIT); return true end, function() return devant_tableau_epoques() and timer > 120 end, 600)

-- La Vallée du Miroir (niveau 66) : positions dans donnees_vallee.lua (VALLEE_DONNEES). Un hub : on y reste.
local DVAL = VALLEE_DONNEES
local VT = function() return _G.ValleeTests end
local function dans_vallee() return dans(LEVEL_VALLEE, 1)() end
local function etoile_vallee(nom, idx)
    local e = DVAL.etoiles[idx]
    ajouter("vallee : etoile " .. nom .. ", sans sortir", function()
            retenir_compteur(); return placer(e[1], e[2] + (idx == 0 and 0 or 100), e[3], 0, idx == 0 and ACT_WATER_IDLE or ACT_FREEFALL) end,
        function()
            aller_etoile_apparue()
            return gMarioStates[0].numStars == compteurAvant + 1 and dans_vallee() and timer > 60
        end, 900)
end
ajouter("vallee : (le bourg) ", function() pousser = nil; VT().effacer(); warp_to_warpnode(LEVEL_VILLAGE, 1, 0, 0x0A); return true end,
    function() return dans_village(1)() and timer > 40 end, 600)
ajouter("vallee : la porte du nord du bourg est ouverte", function() return placer(0, 0, -7250, 0x8000, ACT_WALKING) end,
    function() return dans_vallee() and timer > 60 and au_sol(gMarioStates[0]) end, 600)
etoile_vallee("du clocher a l'envers", 0)
etoile_vallee("du clocher", 1)
etoile_vallee("des aiguilles", 4)
saut("vallee : saut de la 1re a la 2e pierre du clocher", -120, 210, 465, 120, 465, 420, 8)
saut("vallee : saut d'un pilier du belvedere au suivant", -5250, 200, -4250, -5450, -3740, 400, 24)
saut("vallee : saut d'une aiguille a la suivante", 5150, 215, 4650, 5400, 4160, 430, 24)
for k, p in ipairs(DVAL.miroirs) do
    ajouter("vallee : le miroir " .. k .. " s'eveille", function() return placer(p[1], p[2] + 250, p[3], 0, ACT_GROUND_POUND) end,
        function() return VT().nombre() == k and timer > 20 end, 200)
end
etoile_vallee("des trois miroirs", 3)
ajouter("vallee : les 8 pieces rouges font sortir l'etoile", function() retenir_compteur(); return true end, function()
        local o = obj_get_first_with_behavior_id(id_bhvRedCoin)
        if o ~= nil then
            local m = gMarioStates[0]
            m.health = 0x880
            m.pos.x, m.pos.y, m.pos.z = o.oPosX, o.oPosY - 30, o.oPosZ
        else aller_etoile_apparue() end
        return gMarioStates[0].numStars == compteurAvant + 1 and dans_vallee() and timer > 60
    end, 1200)
ajouter("vallee : la porte du sud ramene au bourg, devant la porte du nord", function() pousser = { yaw = 0 }; return placer(0, 600, 12300, 0, ACT_WALKING) end,
    function() if gNetworkPlayers[0].currLevelNum == LEVEL_VILLAGE then pousser = nil end; local m = gMarioStates[0]; return dans_village(1)() and timer > 60 and m.pos.z > -7000 and m.pos.z < -6000 end, 600)

-- Les Coulisses (niveau 65) : la toile du théâtre de Bourg-Champignon (zone 5 du village). Positions
-- dans donnees_coulisses.lua (COULISSES_DONNEES, concaténé avant ce fichier). Une seule zone.
local DC = COULISSES_DONNEES
local PORTE_THEATRE = { -4000, 0, 2100 }   -- (donnees_village.lua : porte_theatre)
local CT = function() return _G.CoulissesTests end
local function dans_coulisses() return dans(LEVEL_COULISSES, 1)() end
local function devant_toile()
    local m = gMarioStates[0]
    return dans_village(5)() and math.abs(m.pos.x) < 700 and m.pos.z > -2200 and m.pos.z < -1100
end
local function retour_coulisses(quoi)
    ajouter("coulisses : (on y retourne) " .. quoi, function() pousser = nil; warp_to_warpnode(LEVEL_COULISSES, 1, 0, 0x0A); return true end,
        function() return dans_coulisses() and timer > 40 end, 600)
end
local function etoile_coulisses(nom, idx)
    local e = DC.etoiles[idx]
    ajouter("coulisses : etoile " .. nom .. " -> devant la toile du theatre", function()
            retenir_compteur(); return placer(e[1], e[2] + 100, e[3], 0, ACT_FREEFALL) end, function()
            aller_etoile_apparue()
            return gMarioStates[0].numStars == compteurAvant + 1 and devant_toile() and timer > 60
        end, 900)
end
local function pile_coulisses(nom, x, y, z, f, duree)
    ajouter("coulisses : " .. nom, function() return placer(x, y + 250, z, 0, ACT_GROUND_POUND) end,
        function() return timer > 10 and f() end, duree or 200)
end
local function pose_sur(nom, x, y, z)
    ajouter("coulisses : on se pose sur " .. nom, function() return placer(x, y + 150, z, 0, ACT_FREEFALL) end,
        function() local m = gMarioStates[0]; return timer > 30 and au_sol(m) and math.abs(m.pos.y - y) < 40 end, 200)
end

ajouter("coulisses : (effacer le carnet des coulisses)", function() CT().effacer(); return true end,
    function() return CT().carnet() == 0 end, 30)
ajouter("theatre : la porte du bourg mene au theatre (zone 5)", function()
        pousser = nil; warp_to_warpnode(LEVEL_VILLAGE, 1, 0, 0x0A); return true end,
    function() return dans_village(1)() and timer > 40 end, 600)
ajouter("theatre : on passe la porte du theatre", function()
        local p = PORTE_THEATRE
        return placer(p[1] + 250, 0, p[3], 0xC000, ACT_IDLE) end,
    function()
        if not dans_village(5)() and timer % 30 == 1 then
            local o = trouver_porte(nil, PORTE_THEATRE[1], PORTE_THEATRE[3])
            if o then aller_vers(o) end
        end
        return dans_village(5)() and timer > 20
    end, 600)
sauter_dans("theatre : saut dans la toile du fond de scene -> les Coulisses", 0, 700, DC.toile_z or -2180,
    LEVEL_COULISSES, 1)
ajouter("coulisses : les machines sont posees (grue, plaque, 3 contrepoids, monte-charge, trappe, 3 decors, rideau)",
    function() return true end, function()
        return timer > 20 and CT().compter("grue_camera") == 1 and CT().compter("plaque_tournante") == 1
            and CT().compter("contrepoids") == 3 and CT().compter("monte_charge") == 1 and CT().compter("trappe_scene") == 1
            and CT().compter("suspendu_soleil") == 1 and CT().compter("suspendu_lune") == 1
            and CT().compter("suspendu_petit_nuage") == 1 and CT().compter("rideau_fer") == 1 and CT().marques() == 0
    end, 150)
-- le plateau 1 : derrière la falaise, les échafaudages et la passerelle
pose_sur("la passerelle du plateau 1", 0, 2400, -1150)
etoile_coulisses("derriere le decor (crete de la falaise)", 0)
retour_coulisses("pour la grue")
ajouter("coulisses : la nacelle de la grue emporte Mario", function()
        local o = CT().premier("grue_camera")
        if o == nil then return false end
        local a = o.oFaceAngleYaw * math.pi / 32768 + 2 * math.pi * 4 / DC.grue.periode
        return placer(o.oPosX + DC.grue.r * math.cos(a), o.oPosY + 460, o.oPosZ - DC.grue.r * math.sin(a), 0, ACT_FREEFALL)
    end, function()
        local m = gMarioStates[0]
        local o = CT().premier("grue_camera")
        return timer > 90 and au_sol(m) and m.marioObj.platform == o and math.abs(m.pos.y - (DC.grue.y + 400)) < 40
    end, 200)
-- le plateau 2 : les taquets des cintres descendent les décors, qui font un escalier vers le nuage
for k, t in ipairs(DC.taquets) do
    pile_coulisses("attaque au sol sur le taquet " .. k .. " -> " .. DC.suspendus[k].nom .. " descend", t[1], t[2], t[3],
        function()
            local o = CT().premier("suspendu_" .. DC.suspendus[k].nom)
            return CT().fait(k - 1) and o ~= nil and math.abs(o.oPosY - DC.suspendus[k].bas) < 2
        end, 300)
end
pose_sur("le sommet de la montagne", DC.sommet[1], DC.sommet[2], DC.sommet[3])
for k, s in ipairs(DC.suspendus) do pose_sur(s.nom .. " (descendu)", s.x, s.bas, s.z) end
etoile_coulisses("du nuage en carton", 1)
-- la dernière prise : trop lent, on la refait ; puis les 5 marques à temps
retour_coulisses("pour le clap")
pile_coulisses("attaque au sol sur le clap -> la prise commence, la 1re marque s'allume", DC.clap.x, DC.clap.y, DC.clap.z,
    function() local p = CT().prise(); return p ~= nil and p.k == 1 and CT().marques() == 1 end)
ajouter("coulisses : trop lent -> « Coupez ! », plus de marque", function() return true end,
    function() return CT().prise() == nil and CT().marques() == 0 end, 450)
pile_coulisses("le clap, prise 2", DC.clap.x, DC.clap.y, DC.clap.z, function() return CT().prise() ~= nil end)
ajouter("coulisses : les 5 marques a temps -> l'etoile de la derniere prise", function() retenir_compteur(); return true end,
    function()
        local p = CT().prise()
        if p ~= nil and p.k > 0 and timer % 40 == 1 then
            local mq = DC.marques[p.k]
            placer(mq[1], mq[2] + 60, mq[3], 0, ACT_FREEFALL)
        end
        aller_etoile_apparue()
        return gMarioStates[0].numStars == compteurAvant + 1 and devant_toile() and timer > 60
    end, 1500)
-- le plateau 3 : le donjon, la trappe, les dessous, le levier
retour_coulisses("pour le donjon")
etoile_coulisses("du donjon de facade", 3)
retour_coulisses("pour la trappe")
pile_coulisses("attaque au sol sur la trappe -> elle s'ouvre, Mario tombe sur le monte-charge",
    (DC.trappe.x0 + DC.trappe.x1) / 2, 0, (DC.trappe.z0 + DC.trappe.z1) / 2, function()
        local m = gMarioStates[0]

        return CT().trappe() == 1 and au_sol(m) and math.abs(m.pos.y - DC.monte_charge[3]) < 40 and m.health > 0x700
            and timer > 60
    end, 300)
ajouter("coulisses : on descend du monte-charge sur la poutre du sud (dessous), il reste en bas", function()
        return placer(DC.monte_charge[1], DC.monte_charge[3] + 150, 3150, 0, ACT_FREEFALL) end,
    function()
        local m, mc = gMarioStates[0], CT().premier("monte_charge")
        return timer > 60 and au_sol(m) and math.abs(m.pos.y - DC.monte_charge[3]) < 40 and mc ~= nil and mc.oAction == 0
            and math.abs(mc.oPosY - DC.monte_charge[3]) < 2
    end, 400)
ajouter("coulisses : on remonte sur le monte-charge -> il remonte jusqu'a la scene", function()
        return placer(DC.monte_charge[1], DC.monte_charge[3] + 150, DC.monte_charge[2], 0, ACT_FREEFALL) end,
    function()
        local m = gMarioStates[0]
        return timer > 60 and au_sol(m) and m.pos.y > -60 end, 400)
retour_coulisses("pour les dessous")
ajouter("coulisses : un contrepoids emporte Mario", plateforme_porte("contrepoids_geo"), function()
        local m = gMarioStates[0]
        return timer > 60 and au_sol(m) and m.pos.y < -500 and m.pos.y > -1400
    end, 200)
local depart_plaque = nil
ajouter("coulisses : la plaque tournante emporte Mario", function()
        local o = CT().premier("plaque_tournante")
        if o == nil then return false end
        local a = o.oFaceAngleYaw * math.pi / 32768
        depart_plaque = { o.oPosX + 600 * math.cos(a), o.oPosZ - 600 * math.sin(a) }
        return placer(depart_plaque[1], o.oPosY + 80, depart_plaque[2], 0, ACT_FREEFALL) end,
    function()
        local m = gMarioStates[0]
        return timer > 60 and au_sol(m) and math.abs(m.pos.y - DC.tournante[2]) < 40
            and dist_xz(m, depart_plaque[1], depart_plaque[2]) > 200
    end, 200)
etoile_coulisses("des dessous de la scene", 4)
retour_coulisses("pour le levier")
pile_coulisses("attaque au sol sur le levier -> le rideau de fer remonte (pour toujours)", DC.levier[1], DC.levier[2], DC.levier[3],
    function()
        local o = CT().premier("rideau_fer")
        return CT().fait(3) and o ~= nil and o.oPosY >= DC.rideau.h
    end, 400)
-- les 8 pièces rouges du jeu : l'étoile sort au-dessus du fauteuil du réalisateur
ajouter("coulisses : les 8 pieces rouges -> l'etoile du fauteuil", function() retenir_compteur(); return true end, function()
        local m = gMarioStates[0]
        if timer % 25 == 1 then
            local o = obj_get_first_with_behavior_id(id_bhvRedCoin)
            if o ~= nil then placer(o.oPosX, o.oPosY + 20, o.oPosZ, 0, ACT_FREEFALL) end
        end
        aller_etoile_apparue()
        return m.numStars == compteurAvant + 1 and devant_toile() and timer > 60
    end, 1500)
retour_coulisses("pour la chute")
ajouter("coulisses : une chute dans le ravin tue -> devant la toile, une vie en moins", function()
        gMarioStates[0].numLives = 6
        compteurAvant = 6
        return placer(0, -1900, -3300, 0, ACT_FREEFALL)
    end, function()
        return devant_toile() and timer > 60 and gMarioStates[0].numLives == compteurAvant - 1
    end, 900)
retour_coulisses("pour les 100 pieces")
ajouter("coulisses : 100 pieces -> l'etoile, on reste dans le niveau", function()
        retenir_compteur(); gMarioStates[0].numCoins = 100; return true end, function()
        aller_etoile_apparue()
        return gMarioStates[0].numStars == compteurAvant + 1 and dans_coulisses() and danse_finie()
    end, 900)
ajouter("coulisses : les 7 etoiles au carnet (bits 23 a 29)", function() return true end,
    function() return (_G.EpoquesTests.carnet() >> 23) & 0x7F == 0x7F end, 30)
retour_coulisses("(les decors descendus et le rideau ouvert restent)")
ajouter("coulisses : a la visite suivante, decors en bas et rideau ouvert", function() return true end, function()
        local ok = timer > 30
        for _, s in ipairs(DC.suspendus) do
            local o = CT().premier("suspendu_" .. s.nom)
            ok = ok and o ~= nil and math.abs(o.oPosY - s.bas) < 2
        end
        local r = CT().premier("rideau_fer")
        return ok and r ~= nil and r.oPosY >= DC.rideau.h
    end, 150)
ajouter("coulisses : Start > Quitter le niveau -> devant la toile", function()
        level_trigger_warp(gMarioStates[0], WARP_OP_EXIT); return true end, function() return devant_toile() and timer > 120 end, 600)

-- Easter egg : le couloir de Bowser. Saut en longueur par-dessus la trappe, à travers le mur
-- invisible, puis le tableau du fond mène au combat contre Bowser.
ajouter("couloir de Bowser : retour au chateau", function() pousser = nil; warp_to_level(LEVEL_CASTLE, 1, 0); return true end,
    dans(LEVEL_CASTLE, 1), 600)
ajouter("couloir de Bowser : saut en longueur par-dessus la trappe, a travers le mur", function()
        local m = gMarioStates[0]
        placer(-5513 + 320, 717, -4324 + 320, 0xA000, ACT_WALKING)
        m.forwardVel = 32
        set_mario_action(m, ACT_LONG_JUMP, 0)
        return true
    end,
    function()
        local m = gMarioStates[0]
        return (m.action & ACT_FLAG_AIR) == 0 and m.pos.y > 700 and m.pos.x + m.pos.z < -10400
    end, 200)
ajouter("couloir de Bowser : le tableau du fond -> combat de Bowser", function() pousser = { yaw = 0xA000 }; return true end,
    dans(LEVEL_BOWSER_1, 1), 900)
ajouter("retour au chateau apres Bowser", function() pousser = nil; warp_to_level(LEVEL_CASTLE, 1, 0); return true end,
    dans(LEVEL_CASTLE, 1), 600)

local suiviL, suiviA, frame = -1, -1, 0
hook_event(HOOK_ON_WARP, function(t, l, a, n, arg) log(string.format("  (warp type=%d niveau=%d zone=%d noeud=0x%X arg=%d)", t, l, a, n, arg)) end)
hook_event(HOOK_BEFORE_WARP, function(l, a, n, arg) log(string.format("  (avant warp vers niveau=%d zone=%d noeud=0x%X arg=%d)", l, a, n, arg)); return nil end)

-- Commandes forcées pour un test : pousser = { haut = true } (stick vers le haut : grimper),
-- ou { yaw = direction du stick (absolue), a = nombre d'images où A est pressé }.
pousser = nil
hook_event(HOOK_BEFORE_MARIO_UPDATE, function(m)
    if m.playerIndex ~= 0 or pousser == nil then return end
    if pousser.haut then
        -- au sommet, il faut relâcher puis repousser le stick pour passer en poirier (comme au jeu)
        pousser.t = (pousser.t or 0) + 1
        local relache = m.action == ACT_CLIMBING_POLE and m.pos.y > m.usedObj.oPosY + m.usedObj.hitboxHeight - 110
            and pousser.t % 20 < 6
        m.controller.stickX, m.controller.stickY, m.controller.stickMag = 0, relache and 0 or 64, relache and 0 or 64
    elseif pousser.yaw then
        local r = (pousser.yaw - m.area.camera.yaw) * math.pi / 32768
        m.controller.stickX = 64 * math.sin(r)
        m.controller.stickY = -64 * math.cos(r)
        m.controller.stickMag = 64
    end
    if (pousser.b or 0) > 0 then
        pousser.b = pousser.b - 1
        m.controller.buttonPressed = m.controller.buttonPressed | B_BUTTON
        m.controller.buttonDown = m.controller.buttonDown | B_BUTTON
    end
    if (pousser.tenirA or 0) > 0 then      -- A tenu (sans nouvel appui) : un saut à pleine hauteur
        pousser.tenirA = pousser.tenirA - 1
        m.controller.buttonDown = m.controller.buttonDown | A_BUTTON
    end
    if (pousser.a or 0) > 0 then
        pousser.a = pousser.a - 1
        m.controller.buttonPressed = m.controller.buttonPressed | A_BUTTON
        m.controller.buttonDown = m.controller.buttonDown | A_BUTTON
    end
end)

hook_event(HOOK_BEFORE_MARIO_UPDATE, function(m)
    if m.playerIndex ~= 0 or parcours == nil or parcours.fini then return end
    local P = parcours
    P.t = P.t + 1
    if TRACE_ROBOT and P.t % 4 == 0 then
        log(string.format("    trace %s t=%d pt=%d X=%d Y=%d Z=%d v=%d action=0x%X sol=%d", P.nom, P.t, P.i, math.floor(m.pos.x),
            math.floor(m.pos.y), math.floor(m.pos.z), math.floor(m.forwardVel), m.action, math.floor(m.floorHeight)))
    end
    m.invincTimer = math.max(m.invincTimer, 2)
    local c = P.pts[P.i]
    local dx, dz = c[1] - m.pos.x, c[2] - m.pos.z
    local d = math.sqrt(dx * dx + dz * dz)
    if d < 90 then
        P.i, P.meilleure = P.i + 1, nil
        if P.i > #P.pts then
            P.fini = true
            m.controller.stickX, m.controller.stickY, m.controller.stickMag = 0, 0, 0
            return
        end
        c = P.pts[P.i]
        dx, dz = c[1] - m.pos.x, c[2] - m.pos.z
        d = math.sqrt(dx * dx + dz * dz)
    end
    if P.meilleure == nil or d < P.meilleure - 20 then P.meilleure, P.tprog = d, P.t end
    local function alerte(quoi)
        P.incidents = P.incidents + 1
        log(string.format("  ALERTE robot %s : %s, vers le point %d (%d, %d) ; X=%d Y=%d Z=%d action=0x%X sol=%s",
            P.nom, quoi, P.i, c[1], c[2], math.floor(m.pos.x), math.floor(m.pos.y), math.floor(m.pos.z), m.action,
            m.floor and string.format("%d (n.y %.2f)", math.floor(m.floorHeight), m.floor.normal.y) or "aucun"))
    end
    if P.t - P.tprog > 75 then
        alerte("bloque")
        local y = find_floor_height(c[1], m.pos.y + 1500, c[2])
        placer(c[1], y + 30, c[2], m.faceAngle.y, ACT_FREEFALL)
        P.tprog, P.meilleure = P.t, nil
        return
    end
    if (m.action & ACT_FLAG_AIR) ~= 0 then
        if (P.air or 0) == 0 then P.yair = m.pos.y end
        P.air = (P.air or 0) + 1
    else
        if (P.air or 0) > 0 and P.yair - m.pos.y > 350 then alerte(string.format("chute de %d", math.floor(P.yair - m.pos.y))) end
        P.air = 0
    end
    local a = m.action
    if (a == ACT_GROUND_BONK or a == ACT_BACKWARD_GROUND_KB or a == ACT_SOFT_BONK or a == ACT_SQUISHED or a == ACT_LEDGE_GRAB)
        and P.derniere ~= a then
        alerte(string.format("action 0x%X (choc, coincé ou rebord)", a))
    end
    P.derniere = a
    local yaw = atan2s(dz, dx)
    local r = (yaw - m.area.camera.yaw) * math.pi / 32768
    m.controller.stickX = 64 * math.sin(r)
    m.controller.stickY = -64 * math.cos(r)
    m.controller.stickMag = 64
end)

-- Robot du toboggan : il vise un point du tracé un peu devant lui (CHEMIN_TOBOGGAN, généré).
robot = nil
hook_event(HOOK_BEFORE_MARIO_UPDATE, function(m)
    if m.playerIndex ~= 0 or robot == nil or gNetworkPlayers[0].currAreaIndex ~= 2 then return end
    robot.temps = (robot.temps or 0) + 1
    -- le point du tracé le plus proche (en cherchant autour du dernier)
    local best, dmin = robot.i, 1e18
    for j = math.max(1, robot.i - 10), math.min(#CHEMIN_TOBOGGAN, robot.i + 25) do
        local p = CHEMIN_TOBOGGAN[j]
        local d = (p[1] - m.pos.x) ^ 2 + (p[3] - m.pos.z) ^ 2 + ((p[2] - m.pos.y) * 2) ^ 2
        if d < dmin then best, dmin = j, d end
    end
    if m.pos.y > 5900 and robot.i > 20 then robot.chutes = robot.chutes + 1; best = 1 end   -- remis en haut
    robot.i = best
    local cible = CHEMIN_TOBOGGAN[math.min(#CHEMIN_TOBOGGAN, best + 3)]
    local yaw = atan2s((cible[6] or cible[3]) - m.pos.z, (cible[5] or cible[1]) - m.pos.x)
    local r = (yaw - m.area.camera.yaw) * math.pi / 32768
    m.controller.stickX = 64 * math.sin(r)
    m.controller.stickY = -64 * math.cos(r)
    m.controller.stickMag = 64
    if robot.temps % 30 == 0 then
        log(string.format("    robot i=%d X=%d Y=%d Z=%d v=%d action=0x%X", best, math.floor(m.pos.x), math.floor(m.pos.y), math.floor(m.pos.z), math.floor(m.forwardVel), m.action))
    end
end)

etoilesForcees = nil   -- global : certaines étapes le règlent elles-mêmes   -- nombre d'étoiles imposé à Mario (la sauvegarde de test en a 6)
local debut = 0

hook_event(HOOK_MARIO_UPDATE, function(m)
    if m.playerIndex ~= 0 then return end
    frame = frame + 1
    local l0, a0 = niv()
    if l0 ~= suiviL or a0 ~= suiviA then
        log(string.format("  [frame %d] niveau %d zone %d  X=%d Y=%d Z=%d action=0x%X", frame, l0, a0, math.floor(m.pos.x), math.floor(m.pos.y), math.floor(m.pos.z), m.action))
        suiviL, suiviA = l0, a0
    end
    debut = debut + 1
    if debut < 150 then return end
    if etoilesForcees then m.numStars = etoilesForcees end
    if m.numLives < 4 then m.numLives = 4 end   -- une longue série de chutes ne doit pas finir en « game over »

    -- Marche automatique vers la porte visee
    if marche ~= nil then
        if m.action == ACT_IDLE or m.action == ACT_WALKING or m.action == ACT_DECELERATING or m.action == ACT_BRAKING then
            m.faceAngle.y = marche.yaw
            if m.action ~= ACT_WALKING then set_mario_action(m, ACT_WALKING, 0) end
            m.forwardVel = 14
        end
        if frame % 8 == 0 then
            local u = m.usedObj
            log(string.format("    marche X=%d Y=%d Z=%d action=0x%X used=%s inter=0x%X", math.floor(m.pos.x), math.floor(m.pos.y), math.floor(m.pos.z), m.action,
                u and string.format("bp2=0x%X it=0x%X", u.oBehParams2ndByte, u.oInteractType) or "nil", m.interactObj and m.interactObj.oInteractType or 0))
        end
    end

    timer = timer + 1
    if timer == -40 then capture(string.format("%02d", etape - 1)) end
    if etape > #etapes then
        if timer == -30 then log("FIN") end
        return
    end
    local e = etapes[etape]

    if timer == 1 then
        parcours = nil              -- un robot d'une étape précédente ne pilote plus Mario
        log(string.format("ETAPE %d : %s", etape, e.nom))
        if e.nom == "porte Galerie" then etoilesForcees = 1 end
        if e.nom:find("(0 etoile)", 1, true) then etoilesForcees = 0 end
        if e.nom:find("(14 etoiles)", 1, true) then etoilesForcees = 14 end
        if e.nom:find("(29 etoiles)", 1, true) then etoilesForcees = 29 end
        if e.nom == "donner 20 etoiles" or e.nom:find("30 etoiles", 1, true) then etoilesForcees = 30 end
        if not e.action() then log("ECHEC (action) " .. e.nom); etape = etape + 1; timer = 0; marche = nil end
        return
    end

    if timer < 20 then return end
    local ok = e.condition ~= nil and e.condition()
    if ok then
        marche = nil
        local l, a = niv()
        log(string.format("OK %s  (niveau %d zone %d, X=%d Y=%d Z=%d, action=0x%X)", e.nom, l, a, math.floor(m.pos.x), math.floor(m.pos.y), math.floor(m.pos.z), m.action))
        etape = etape + 1
        timer = -90
    elseif timer > e.limite then
        marche = nil
        local l, a = niv()
        if e.condition == nil then
            log(string.format("OK %s : bloque comme prevu (niveau %d zone %d)", e.nom, l, a))
        else
            log(string.format("ECHEC %s  (niveau %d zone %d, X=%d Y=%d Z=%d, action=0x%X)", e.nom, l, a, math.floor(m.pos.x), math.floor(m.pos.y), math.floor(m.pos.z), m.action))
        end
        etape = etape + 1
        timer = -90
    end

end)
