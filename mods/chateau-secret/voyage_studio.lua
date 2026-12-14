-- Les Coulisses (niveau 65, outils/aventure_coulisses.py ; plan : docs/coulisses_conception.md)
-- Un studio de cinéma, la nuit. On y entre par la toile peinte du théâtre de Bourg-Champignon (zone 5
-- du village). Un vrai niveau (types_niveaux.lua) en une seule zone, très longue, qui fait une boucle :
-- l'allée des artistes -> plateau 1 (la Forêt de carton) -> le ravin des décors (la grue) -> plateau 2
-- (la Montagne, les cintres) -> la rue des loges -> plateau 3 (le Château de façade, les dessous) ->
-- le rideau de fer -> l'allée.
-- Ce qui reste fait pour toujours (carnet « coulisses ») : les trois décors suspendus descendus, le
-- rideau de fer ouvert. Les pièces rouges sont celles du jeu (une seule zone : le jeu les compte seul).
--
-- Ce fichier est lu après voyage_epoques.lua (ordre alphabétique) : numéro 65.

LEVEL_COULISSES = level_register("level_coulisses_entry", COURS_TABLEAUX, "LES COULISSES", "coulisses", 28000,
                                 0x28, 0x28, 0x28)
if LEVEL_COULISSES ~= 65 then
    log_to_console(string.format("Chateau Secret : Coulisses au niveau %d (attendu 65)", LEVEL_COULISSES))
end

local D = COULISSES_DONNEES

-- Les étoiles, dans le carnet du mod (bits 23 à 29)
TABLEAUX_CARNET[LEVEL_COULISSES] = { nom = "Les Coulisses", nb = 7, etoiles = {
    [0] = { nil, 23, "Derrière le décor" },
    [1] = { nil, 24, "Le nuage en carton" },
    [2] = { nil, 25, "La dernière prise" },
    [3] = { nil, 26, "Le donjon de façade" },
    [4] = { nil, 27, "Les dessous de la scène" },
    [5] = { nil, 28, "Les 8 pièces rouges du studio" },
    [6] = { nil, 29, "100 pièces en coulisses" },
} }
local ETOILES = TABLEAUX_CARNET[LEVEL_COULISSES].etoiles
local CENT = 6
ETOILE_CENT[LEVEL_COULISSES] = CENT

-- Ce qui reste fait pour toujours (carnet « coulisses », effacé avec le fichier de sauvegarde)
table.insert(CLES_CARNET, "coulisses")
local SOLEIL, LUNE, NUAGE, RIDEAU = 0, 1, 2, 3
local function fait(b) return carnet_lire("coulisses") & (1 << b) ~= 0 end
local function faire(b) carnet_cocher("coulisses", b) end

local function lieu()
    local np = gNetworkPlayers[0]
    return np.currLevelNum, np.currAreaIndex
end

local function son(m, s)
    play_sound(s, m.marioObj.header.gfx.cameraToObject)
end

local function dist2(m, x, z)
    return (m.pos.x - x) ^ 2 + (m.pos.z - z) ^ 2
end

---------------------------------------------------------------------------
-- Les objets
---------------------------------------------------------------------------
local function modele(nom) return smlua_model_util_get_id(nom .. "_geo") end
local E_MODEL_MARQUE = modele("marque_prise")
local E_MODEL_BATON = modele("clap_baton")

local function init_decor(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_ACTIVE_FROM_AFAR
    o.oDrawingDistance = 30000
end

local function deplacer(o, x, y, z)
    o.oVelX, o.oVelY, o.oVelZ = x - o.oPosX, y - o.oPosY, z - o.oPosZ
    o.oPosX, o.oPosY, o.oPosZ = x, y, z
end

-- les machines qui portent Mario : une collision, et une fonction qui les fait bouger
local machines = {}
local function bhv_machine(nom, distance, boucle)
    local col = smlua_collision_util_get(nom .. "_collision")
    local id = hook_behavior(nil, OBJ_LIST_SURFACE, true, function(o)
        init_decor(o)
        o.collisionData = col
        o.oCollisionDistance = distance
    end, function(o)
        if boucle ~= nil then boucle(o) end
        load_object_collision_model()
    end)
    machines[nom] = { id = id, modele = modele(nom) }
    return id
end
local function compter(nom)
    local n, o = 0, obj_get_first_with_behavior_id(machines[nom].id)
    while o ~= nil do
        n = n + 1
        o = obj_get_next_with_same_behavior_id(o)
    end
    return n
end
local function premier(nom) return obj_get_first_with_behavior_id(machines[nom].id) end

local jeu = {}

-- la grue de caméra : elle tourne sur son mât, au-dessus du ravin (14 secondes par tour)
local VITESSE_GRUE = math.floor(65536 / D.grue.periode)
bhv_machine("grue_camera", 1800, function(o)
    o.oAngleVelYaw = VITESSE_GRUE
    o.oFaceAngleYaw = (o.oFaceAngleYaw + VITESSE_GRUE) & 0xFFFF
    o.oMoveAngleYaw = o.oFaceAngleYaw
end)

-- la plaque tournante des dessous
bhv_machine("plaque_tournante", 1000, function(o)
    local v = D.tournante[4]
    o.oAngleVelYaw = v
    o.oFaceAngleYaw = (o.oFaceAngleYaw + v) & 0xFFFF
    o.oMoveAngleYaw = o.oFaceAngleYaw
end)

-- les contrepoids : ils montent et descendent sur leurs chaînes
local function hauteur_contrepoids(c, t)
    local bas, haut, periode, decalage = c[3], c[4], c[5], c[6]
    return bas + (haut - bas) * (0.5 - 0.5 * math.cos(2 * math.pi * ((t + decalage) % periode) / periode))
end
bhv_machine("contrepoids", 700, function(o)
    local c = D.contrepoids[o.oBehParams2ndByte]
    deplacer(o, c[1], hauteur_contrepoids(c, get_global_timer()), c[2])
end)

-- le monte-charge : il attend en bas ; quand Mario remonte dessus, il monte jusqu'au plancher de la
-- scène (la trappe s'ouvre), attend que Mario descende, puis redescend.
local MC = D.monte_charge
bhv_machine("monte_charge", 700, function(o)
    local x, z, bas, haut = MC[1], MC[2], MC[3], MC[4]
    local m = gMarioStates[0]
    -- (Mario debout sur le plateau : d'après sa position, la plateforme du moteur se met à jour trop tard)
    local dessus = (m.action & ACT_FLAG_AIR) == 0 and math.abs(m.pos.x - x) < 210 and math.abs(m.pos.z - z) < 210
        and math.abs(m.pos.y - o.oPosY) < 40
    local y = o.oPosY
    if o.oAction == 0 then                         -- en bas
        -- (Mario, dans les dessous, l'a quitté : la prochaine fois qu'il monte dessus, on monte)
        -- (sous le plancher de la scène, assez bas : pas pendant la chute par la trappe)
        if not dessus and m.pos.y < bas + 300 and (m.action & ACT_FLAG_AIR) == 0 then jeu.mc_quitte = true end
        if dessus and jeu.mc_quitte and o.oTimer > 30 then
            o.oAction = 1
            o.oTimer = 0
            jeu.ouvrir_trappe = true
            son(m, SOUND_ENV_ELEVATOR1)
        end
        y = bas
    elseif o.oAction == 1 then                     -- il monte
        y = math.min(haut, y + 12)
        if y >= haut then
            o.oAction = 2
            o.oTimer = 0
        end
    elseif o.oAction == 2 then                     -- en haut
        y = haut
        if dessus then o.oTimer = 0 end
        if o.oTimer > 60 then
            o.oAction = 3
            o.oTimer = 0
        end
    else                                           -- il redescend
        y = math.max(bas, y - 12)
        if y <= bas then
            o.oAction = 0
            o.oTimer = 0
            jeu.mc_quitte = false
        end
    end
    deplacer(o, x, y, z)
end)

-- la trappe de la scène : charnière au nord ; une attaque au sol, et elle bascule vers le bas
bhv_machine("trappe_scene", 700, function(o)
    local cible = o.oAction == 1 and 0x4000 or 0
    local p = o.oFaceAnglePitch
    if p ~= cible then
        local pas = o.oAction == 1 and math.min(0x900, 0x200 + o.oTimer * 0x100) or 0x400
        if p < cible then p = math.min(cible, p + pas) else p = math.max(cible, p - pas) end
        o.oFaceAnglePitch = p
        o.oMoveAnglePitch = p
    end
end)

-- les décors suspendus : un disque de carton au bout de ses cordes ; une fois descendu, il le reste
bhv_machine("suspendu_soleil", 700, nil)
bhv_machine("suspendu_lune", 700, nil)
bhv_machine("suspendu_petit_nuage", 700, nil)
local function suspendu_update(o)
    local s = D.suspendus[o.oBehParams2ndByte]
    if o.oAction == 1 then
        local y = math.max(s.bas, o.oPosY - 14)
        deplacer(o, s.x, y, s.z)
        if y <= s.bas then o.oAction = 2 end
    else
        o.oVelY = 0
    end
end

-- le rideau de fer : il remonte dans le mur quand on abaisse le levier
bhv_machine("rideau_fer", 900, function(o)
    local r = D.rideau
    local cible = o.oAction == 1 and (r.h + 40) or 0
    local y = o.oPosY
    if y < cible then deplacer(o, r.x, math.min(cible, y + 10), (r.z0 + r.z1) / 2) else o.oVelY = 0 end
end)

-- les décors sans collision : les marques de tournage, le bâton du clap
local id_bhvDecorStudio = hook_behavior(nil, OBJ_LIST_DEFAULT, true, init_decor, function(o)
    if o.oBehParams2ndByte == 1 then              -- la marque : son faisceau palpite
        local s = 1 + 0.06 * math.sin(get_global_timer() * 0.25)
        obj_scale_xyz(o, s, 1, s)
    elseif o.oBehParams2ndByte == 2 then          -- le bâton du clap : ouvert, puis claque
        local cible = o.oAction == 1 and 0 or 0x1C00
        local r = o.oFaceAngleRoll
        if o.oAction == 1 then r = math.max(0, r - 0x700) else r = math.min(cible, r + 0x200) end
        o.oFaceAngleRoll = r
        if o.oAction == 1 and o.oTimer > 40 then o.oAction = 0 end
    end
end)
local function decors(genre, f)
    local o = obj_get_first_with_behavior_id(id_bhvDecorStudio)
    while o ~= nil do
        if o.oBehParams2ndByte == genre then f(o) end
        o = obj_get_next_with_same_behavior_id(o)
    end
end

---------------------------------------------------------------------------
-- Les étoiles données (la dernière prise, les 100 pièces)
---------------------------------------------------------------------------
local recompenses = {}
local id_bhvDonneurStudio = hook_behavior(nil, OBJ_LIST_DEFAULT, true, function(o)
    o.oFlags = OBJ_FLAG_ACTIVE_FROM_AFAR
end, function(o)
    local idx = (o.oBehParams >> 24) & 0xFF
    if recompenses[idx] == true then
        recompenses[idx] = "donnee"
        if idx == CENT then
            spawn_no_exit_star(o.oHomeX, o.oHomeY, o.oHomeZ)
        else
            spawn_default_star(o.oHomeX, o.oHomeY, o.oHomeZ)
        end
        obj_mark_for_deletion(o)
    end
end)
local function donner(idx, depuis, vers)
    if recompenses[idx] ~= nil then return end
    recompenses[idx] = true
    spawn_non_sync_object(id_bhvDonneurStudio, E_MODEL_NONE, depuis[1], depuis[2], depuis[3], function(o)
        o.oBehParams = idx << 24
        o.oHomeX, o.oHomeY, o.oHomeZ = vers[1], vers[2], vers[3]
    end)
end

---------------------------------------------------------------------------
-- Les dialogues (remplacés seulement pendant la visite)
---------------------------------------------------------------------------
local NOMS_SUSPENDUS = { "le soleil", "la lune", "le petit nuage" }
local function textes()
    local t = {
        [DIALOG_123] = "Bienvenue au studio ! On\ntourne cette nuit. Le\nplateau 1, c'est la\nforet : de face, c'est\njoli... mais le vrai\nchemin passe DERRIERE\nles decors. Et 8 pieces\nrouges trainent dans le\nstudio : le fauteuil du\nrealisateur t'attend.",
        [DIALOG_125] = "Une attaque au sol sur\nle clap, et on tourne !\nSuis les marques de\nlumiere, une par une,\njusqu'au sommet de la\nmontagne. 10 secondes\npar marque. Pas une de\nplus ! Moteur...",
        [DIALOG_126] = "Le donjon du chateau ?\nDe face, c'est un mur\nlisse. Mais ce n'est\nqu'une facade ! Derriere,\nles machinistes montent\npar une cheminee de\nplanches, en sautant\nd'un mur a l'autre.",
        [DIALOG_127] = "Psst ! Sous la scene,\nil y a les dessous :\ncontrepoids, plaque\ntournante, poutres...\nLa trappe s'ouvre d'une\nattaque au sol, et le\nmonte-charge te\nremontera.",
    }
    local n = (fait(SOLEIL) and 1 or 0) + (fait(LUNE) and 1 or 0) + (fait(NUAGE) and 1 or 0)
    if n == 3 then
        t[DIALOG_124] = "Les trois decors sont\ndescendus ! Depuis le\nsommet de la montagne,\nle soleil, la lune et le\npetit nuage font un\nescalier vers le grand\nnuage..."
    else
        t[DIALOG_124] = string.format("La-haut, dans les\ncintres, trois taquets\nretiennent les decors\nsuspendus. Une attaque\nau sol sur un taquet,\net le decor descend.\nMonte par la tour de\nregie ! (%d / 3)", n)
    end
    if fait(RIDEAU) then
        t[DIALOG_127] = t[DIALOG_127] .. "\nEt merci d'avoir ouvert\nle rideau de fer !"
    else
        t[DIALOG_127] = t[DIALOG_127] .. "\nLe levier, pres du mur\nest, ouvre le rideau de\nfer : un raccourci vers\nl'allee."
    end
    return t
end
local actifs, derniers = false, {}
local BULLE_ETOILE, BULLE_PALIERS = nil, nil
local function dialogues(oui)
    if oui then
        if not actifs then
            actifs = true
            BULLE_ETOILE = gBehaviorValues.ShowStarDialog
            BULLE_PALIERS = gBehaviorValues.ShowStarMilestones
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
        gBehaviorValues.ShowStarDialog = BULLE_ETOILE
        gBehaviorValues.ShowStarMilestones = BULLE_PALIERS
    end
end

---------------------------------------------------------------------------
-- Poser les machines (une fois par visite)
---------------------------------------------------------------------------
local function machine(nom, x, y, z, reglage)
    return spawn_non_sync_object(machines[nom].id, machines[nom].modele, x, y, z, reglage)
end

local function poser()
    if jeu.poses then return end
    jeu.poses = true
    local g = D.grue
    machine("grue_camera", g.x, g.y, g.z, nil)
    local tt = D.tournante
    machine("plaque_tournante", tt[1], tt[2], tt[3], nil)
    for k, c in ipairs(D.contrepoids) do
        machine("contrepoids", c[1], hauteur_contrepoids(c, get_global_timer()), c[2], function(o)
            o.oBehParams2ndByte = k
        end)
    end
    jeu.mc_quitte = false
    machine("monte_charge", MC[1], MC[3], MC[2], nil)
    local tr = D.trappe
    machine("trappe_scene", (tr.x0 + tr.x1) / 2, 0, tr.z0, nil)
    for k, s in ipairs(D.suspendus) do
        local bas = fait(k - 1)
        machine("suspendu_" .. s.nom, s.x, bas and s.bas or s.haut, s.z, function(o)
            o.oBehParams2ndByte = k
            o.oAction = bas and 2 or 0
        end)
    end
    local r = D.rideau
    machine("rideau_fer", r.x, fait(RIDEAU) and (r.h + 40) or 0, (r.z0 + r.z1) / 2, function(o)
        o.oAction = fait(RIDEAU) and 1 or 0
    end)
    local c = D.clap
    spawn_non_sync_object(id_bhvDecorStudio, E_MODEL_BATON, c.x - c.demi_x, c.y, c.z, function(o)
        o.oBehParams2ndByte = 2
        o.oFaceAngleRoll = 0x1C00
    end)
end

-- les décors suspendus suivent leur propre boucle (le comportement générique n'en a pas)
local function suspendus_update()
    for k, s in ipairs(D.suspendus) do
        local o = premier("suspendu_" .. s.nom)
        if o ~= nil then suspendu_update(o) end
    end
end

---------------------------------------------------------------------------
-- Les mécanismes
---------------------------------------------------------------------------
local function pile(m, cx, cz, demi_x, demi_z, y)
    return m.action == ACT_GROUND_POUND_LAND and jeu.action ~= ACT_GROUND_POUND_LAND
        and math.abs(m.pos.x - cx) <= demi_x and math.abs(m.pos.z - cz) <= demi_z and math.abs(m.pos.y - y) < 80
end

-- les taquets des cintres : chacun descend un décor
local function taquets_update(m)
    for k, t in ipairs(D.taquets) do
        if pile(m, t[1], t[3], 160, 160, t[2]) then
            local b = k - 1
            if fait(b) then
                djui_popup_create(string.format("Ce taquet est déjà défait :\n%s est descendu.", NOMS_SUSPENDUS[k]), 2)
                return
            end
            faire(b)
            son(m, SOUND_GENERAL_ELEVATOR_MOVE_2)
            son(m, SOUND_GENERAL2_RIGHT_ANSWER)
            local o = premier("suspendu_" .. D.suspendus[k].nom)
            if o ~= nil then o.oAction = 1 end
            local n = (fait(SOLEIL) and 1 or 0) + (fait(LUNE) and 1 or 0) + (fait(NUAGE) and 1 or 0)
            djui_popup_create(string.format("Le taquet lâche : %s descend !\n(%d / 3 décors)", NOMS_SUSPENDUS[k], n), 3)
            return
        end
    end
end

-- la trappe de la scène
local function trappe_update(m)
    local tr = D.trappe
    local o = premier("trappe_scene")
    if o == nil then return end
    local cx, cz = (tr.x0 + tr.x1) / 2, (tr.z0 + tr.z1) / 2
    if o.oAction == 0 and (jeu.ouvrir_trappe or pile(m, cx, cz, (tr.x1 - tr.x0) / 2 + 20, (tr.z1 - tr.z0) / 2 + 20, 0)) then
        o.oAction = 1
        o.oTimer = 0
        son(m, SOUND_GENERAL_OPEN_IRON_DOOR)
        if not jeu.ouvrir_trappe then
            djui_popup_create("La trappe s'ouvre sous tes pieds !", 2)
        end
    end
    jeu.ouvrir_trappe = false
    -- elle se referme quand Mario est loin (au-dessus) et que le monte-charge est en bas
    local mc = premier("monte_charge")
    if o.oAction == 1 and o.oTimer > 150 and m.pos.y > -50 and dist2(m, cx, cz) > 900 * 900
        and mc ~= nil and mc.oAction == 0 then
        o.oAction = 0
        son(m, SOUND_GENERAL_CLOSE_IRON_DOOR)
    end
end

-- le levier et le rideau de fer
local function levier_update(m)
    if fait(RIDEAU) then return end
    local l = D.levier
    if pile(m, l[1], l[3], 160, 160, l[2]) or (m.action == ACT_GROUND_POUND_LAND and jeu.action ~= ACT_GROUND_POUND_LAND
        and dist2(m, l[1], l[3]) < 200 * 200 and math.abs(m.pos.y - l[2]) < 160) then
        faire(RIDEAU)
        son(m, SOUND_GENERAL_BIG_CLOCK)
        son(m, SOUND_GENERAL2_RIGHT_ANSWER)
        local o = premier("rideau_fer")
        if o ~= nil then o.oAction = 1 end
        djui_popup_create("Le rideau de fer remonte :\nun raccourci vers l'allée des artistes !", 3)
    end
end

-- la dernière prise : le clap, puis cinq marques à atteindre à temps, la dernière au sommet
local DUREE_MARQUE = 300
local function prise_update(m)
    local c = D.clap
    local p = jeu.prise
    if p == nil then
        if pile(m, c.x, c.z, c.demi_x + 20, c.demi_z + 20, c.y) then
            decors(2, function(o)
                o.oAction = 1
                o.oTimer = 0
            end)
            son(m, SOUND_GENERAL_BOX_LANDING)
            son(m, SOUND_MENU_STAR_SOUND_LETS_A_GO)
            djui_popup_create("Silence, on tourne !\nScène 1, prise 1... Action !", 3)
            jeu.prise = { k = 0, fin = 0 }
            p = jeu.prise
        else
            return
        end
    end
    if p.k == 0 or p.atteinte then
        -- la marque suivante s'allume
        p.k = p.k + 1
        p.atteinte = false
        p.fin = get_global_timer() + DUREE_MARQUE
        decors(1, function(o) obj_mark_for_deletion(o) end)
        local mq = D.marques[p.k]
        spawn_non_sync_object(id_bhvDecorStudio, E_MODEL_MARQUE, mq[1], mq[2] + 2, mq[3], function(o)
            o.oBehParams2ndByte = 1
        end)
        return
    end
    local mq = D.marques[p.k]
    if (m.action & ACT_FLAG_AIR) == 0 and dist2(m, mq[1], mq[3]) < 170 * 170 and math.abs(m.pos.y - mq[2]) < 100 then
        son(m, SOUND_MENU_COLLECT_SECRET)
        if p.k >= #D.marques then
            decors(1, function(o) obj_mark_for_deletion(o) end)
            jeu.prise = nil
            son(m, SOUND_GENERAL2_RIGHT_ANSWER)
            djui_popup_create("Coupez ! C'est dans la boîte !", 3)
            donner(2, { mq[1], mq[2] + 100, mq[3] }, D.etoiles[2])
        else
            p.atteinte = true
        end
        return
    end
    if get_global_timer() > p.fin then
        decors(1, function(o) obj_mark_for_deletion(o) end)
        jeu.prise = nil
        son(m, SOUND_MENU_CAMERA_BUZZ)
        djui_popup_create("Coupez ! Trop lent...\nOn la refait : retourne au clap.", 3)
    end
end

hook_event(HOOK_ON_HUD_RENDER, function()
    local p = jeu.prise
    if p == nil or p.k == 0 or lieu() ~= LEVEL_COULISSES then return end
    djui_hud_set_resolution(RESOLUTION_N64)
    djui_hud_set_font(FONT_HUD)
    djui_hud_set_color(255, 255, 255, 255)
    local reste = math.max(0, p.fin - get_global_timer())
    local t = string.format("%d/%d  %.0f", p.k, #D.marques, math.ceil(reste / 30))
    djui_hud_print_text(t, djui_hud_get_screen_width() / 2 - djui_hud_measure_text(t) / 2, 200, 1)
end)

local function cent_pieces(m)
    if not jeu.cent and m.numCoins >= 100 then
        jeu.cent = true
        donner(CENT, { m.pos.x, m.pos.y, m.pos.z }, { m.pos.x, m.pos.y + 300, m.pos.z })
    end
end

local function chute_update(m)
    if m.pos.y < D.mort and not jeu.chute then
        jeu.chute = true
        play_character_sound(m, CHAR_SOUND_WAAAOOOW)
        level_trigger_warp(m, WARP_OP_DEATH)
    end
end

local function entree(m)
    jeu, recompenses = { tz = 0 }, {}
    djui_popup_create(string.format("Les Coulisses\n%d / 7 étoiles", etoiles_trouvees(LEVEL_COULISSES)), 3)
    if m.health < 0x100 then m.health = 0x880 end
end

---------------------------------------------------------------------------
-- La boucle
---------------------------------------------------------------------------
local lieuPrecedent = { 0, 0 }
hook_event(HOOK_ON_WARP, function()
    if lieu() ~= LEVEL_COULISSES then return end
    jeu.poses = nil
    local m = gMarioStates[0]
    if m.health < 0x100 then m.health = 0x880 end
end)

hook_event(HOOK_MARIO_UPDATE, function(m)
    if m.playerIndex ~= 0 then return end
    local niv, zone = lieu()
    if niv ~= LEVEL_COULISSES then
        dialogues(false)
        lieuPrecedent = { niv, zone }
        return
    end
    if niv ~= lieuPrecedent[1] or zone ~= lieuPrecedent[2] then
        entree(m)
        lieuPrecedent = { niv, zone }
    end
    jeu.tz = (jeu.tz or 0) + 1
    dialogues(true)
    regler_etoiles_carnet(ETOILES, true, CENT)
    if plongeon_en_cours() then return end
    poser()
    suspendus_update()
    taquets_update(m)
    trappe_update(m)
    levier_update(m)
    prise_update(m)
    cent_pieces(m)
    chute_update(m)
    jeu.action = m.action
end)

-- (pour les tests : outils/tests/testeur.lua)
_G.CoulissesTests = {
    fait = fait,
    carnet = function() return carnet_lire("coulisses") end,
    effacer = function()
        for b = 0, 3 do carnet_effacer("coulisses", b) end
    end,
    compter = compter,
    premier = premier,
    prise = function() return jeu.prise end,
    marques = function()
        local n = 0
        decors(1, function() n = n + 1 end)
        return n
    end,
    trappe = function()
        local o = premier("trappe_scene")
        return o and o.oAction or -1
    end,
}

hook_chat_command("coulisses", "Aller dans Les Coulisses (le studio du théâtre de Bourg-Champignon)", function(msg)
    warp_to_warpnode(LEVEL_COULISSES, 1, 0, 0x0A)
    return true
end)
