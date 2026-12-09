-- Le cachot secret, sous le hall du château (LEVEL_SALLE_SECRETE, généré par outils/generer_salle.py).
-- 3 pilonnages sur l'emblème du hall (main.lua) : la trappe s'ouvre, Mario tombe dans le cachot. Un
-- coffre vivant (il saute et mord) garde l'étoile : un coup (poing, pied, pilonnage) le calme, il
-- s'ouvre et l'étoile en sort. Un vieux Toad est enfermé à côté. Une corde pend de la trappe : en haut,
-- on ressort dans le hall.

local E_TRAPPE_G = smlua_model_util_get_id("trappe_hall_g_geo")
local E_TRAPPE_D = smlua_model_util_get_id("trappe_hall_d_geo")
local E_TROU = smlua_model_util_get_id("trou_hall_geo")
local E_COFFRE = smlua_model_util_get_id("coffre_geo")
local COL_COFFRE = smlua_collision_util_get("coffre_collision")
local E_COUVERCLE = smlua_model_util_get_id("couvercle_geo")

local ETOILE_CACHOT = 5                     -- bit 5 des étoiles secrètes du château (cours « aucun »)
local COFFRE = { x = 0, z = -850 }          -- au fond du cachot, ouvert vers le sud (+z)
local COFFRE_MUR = { x0 = -900, x1 = 900, z0 = -1080, z1 = 650 }   -- où il peut sauter
local CORDE_HAUT = 1750                     -- en haut de la corde : retour dans le hall
local DEMI_TRAPPE = 266                     -- l'emblème du hall : 2 x 266 de côté (generer_salle.py)
local CENTRE_EMBLEME = { x = -1023, z = 717 }

---------------------------------------------------------------------------
-- La trappe du hall
---------------------------------------------------------------------------
local trappe = nil          -- { t0, x, y, z } : la trappe s'ouvre (et Mario tombe)
local sortieTrappe = false  -- on remonte du cachot : Mario ressort de la trappe dans le hall

local function battant_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_ACTIVE_FROM_AFAR
    o.oDrawingDistance = 8000
end
local function battant_boucle(o)
    if trappe == nil then obj_mark_for_deletion(o) return end
    if obj_has_model_extended(o, E_TROU) ~= 0 then return end      -- (le trou noir reste à plat)
    local t = get_global_timer() - trappe.t0
    if _G.CachotTests ~= nil and _G.CachotTests.t_trappe ~= nil then t = _G.CachotTests.t_trappe end   -- (photos)
    -- les deux battants basculent vers le bas, dans le trou, de plus en plus vite. Le sol du hall
    -- est plein (il cacherait un battant passé dessous) : vu d'en haut, un battant qui pend dans le
    -- vide se replie vers sa charnière ; c'est ce qu'on dessine (il rétrécit vers son bord).
    local a = math.min(1, (t / 10) ^ 2)
    obj_scale_xyz(o, math.max(0.03, math.cos(a * math.pi / 2)), 1, 1)
end
local id_bhvBattant = hook_behavior(nil, OBJ_LIST_DEFAULT, true, battant_init, battant_boucle, "bhvCachotBattant")

-- Mario tombe dans la trappe : une action à lui, sans collisions ; il reste en place (le sol du hall
-- est toujours là) et seule son image descend dans le trou noir.
ACT_CHUTE_TRAPPE = allocate_mario_action(ACT_GROUP_CUTSCENE | ACT_FLAG_INTANGIBLE | ACT_FLAG_INVULNERABLE)
local ATTENTE_CHUTE = 16                    -- le temps de voir le trou (et de comprendre...)
local function act_chute_trappe(m)
    local t = m.actionTimer
    if _G.CachotTests == nil or _G.CachotTests.pause == nil or t < _G.CachotTests.pause then
        m.actionTimer = t + 1        -- (les tests peuvent figer la chute pour la photographier)
    end
    m.vel.x, m.vel.y, m.vel.z, m.forwardVel = 0, 0, 0, 0
    local gfx = m.marioObj.header.gfx
    local d = 0
    if t < ATTENTE_CHUTE then
        set_character_animation(m, CHAR_ANIM_IDLE_HEAD_LEFT)       -- il regarde le vide sous ses pieds
    else
        if t == ATTENTE_CHUTE then play_character_sound(m, CHAR_SOUND_WAAAOOOW) end
        set_character_animation(m, CHAR_ANIM_GENERAL_FALL)
        local u = t - ATTENTE_CHUTE
        d = 2.2 * u * u
    end
    gfx.pos.x, gfx.pos.y, gfx.pos.z = m.pos.x, m.pos.y - d, m.pos.z
    gfx.angle.x, gfx.angle.y, gfx.angle.z = 0, m.faceAngle.y, 0
    if t == ATTENTE_CHUTE + 26 then
        trappe = nil
        warp_to_level(LEVEL_SALLE_SECRETE, 1, 0)
    end
    return 0
end
hook_mario_action(ACT_CHUTE_TRAPPE, act_chute_trappe)

-- Appelé par main.lua au 3e pilonnage sur l'emblème
function ouvrir_trappe(m, x, z)
    if trappe ~= nil then return end
    x, z = CENTRE_EMBLEME.x, CENTRE_EMBLEME.z      -- (la trappe est l'emblème lui-même)
    local y = m.floorHeight
    trappe = { t0 = get_global_timer(), x = x, y = y, z = z }
    spawn_non_sync_object(id_bhvBattant, E_TROU, x, y + 6, z, nil)   -- (au-dessus de l'emblème, peint en décalque)
    -- chaque battant a sa charnière sur le bord extérieur de l'emblème
    spawn_non_sync_object(id_bhvBattant, E_TRAPPE_G, x - DEMI_TRAPPE, y + 8, z, nil)
    spawn_non_sync_object(id_bhvBattant, E_TRAPPE_D, x + DEMI_TRAPPE, y + 8, z, nil)
    play_sound(SOUND_GENERAL_CASTLE_TRAP_OPEN, m.marioObj.header.gfx.cameraToObject)
    set_camera_shake_from_hit(SHAKE_SMALL_DAMAGE)
    -- Mario se retrouve au-dessus du trou
    m.pos.x, m.pos.z = x, z
    drop_and_set_mario_action(m, ACT_CHUTE_TRAPPE, 0)
end


---------------------------------------------------------------------------
-- Le coffre qui mord
---------------------------------------------------------------------------
local COFFRE_DORT, COFFRE_EVEILLE, COFFRE_CALME, COFFRE_OUVERT = 0, 1, 2, 3
local couvercle = nil
local dejaMordu, dejaVuCoffre = false, false

local function coffre_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_ACTIVE_FROM_AFAR
    o.collisionData = COL_COFFRE
    o.oCollisionDistance = 600
    o.oDrawingDistance = 8000
    o.oAction = COFFRE_DORT
    o.oBehParams = ETOILE_CACHOT << 24      -- spawn_no_exit_star : l'étoile n°5 des étoiles secrètes
    o.oHomeY = o.oPosY
end

local function couvercle_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_ACTIVE_FROM_AFAR
    o.oDrawingDistance = 8000
end
local function couvercle_boucle(o)
    if o.parentObj == nil or o.parentObj == o or (o.parentObj.activeFlags & ACTIVE_FLAG_ACTIVE) == 0 then
        obj_mark_for_deletion(o)
        return
    end
    local c = o.parentObj
    -- la charnière : à l'arrière de la caisse, en haut
    o.oPosX = c.oPosX - sins(c.oFaceAngleYaw) * 124
    o.oPosY = c.oPosY + 150
    o.oPosZ = c.oPosZ - coss(c.oFaceAngleYaw) * 124
    o.oFaceAngleYaw = c.oFaceAngleYaw
    o.oFaceAnglePitch = -c.oAngleVelPitch      -- l'ouverture, réglée par le coffre (vers le haut)
end
local id_bhvCouvercle = hook_behavior(nil, OBJ_LIST_DEFAULT, true, couvercle_init, couvercle_boucle, "bhvCachotCouvercle")

local function coffre_mord(m, o)
    m.hurtCounter = m.hurtCounter + 4          -- un quartier de vie
    m.invincTimer = 50
    m.faceAngle.y = obj_angle_to_object(m.marioObj, o)
    set_mario_action(m, ACT_BACKWARD_AIR_KB, 0)
    m.forwardVel, m.vel.y = -32, 24
    play_sound(SOUND_MARIO_ATTACKED, m.marioObj.header.gfx.cameraToObject)
    if not dejaMordu then
        dejaMordu = true
        djui_popup_create("Aïe ! Il mord !", 2)
    end
end

local function mario_frappe(m)
    local a = m.action
    return a == ACT_PUNCHING or a == ACT_MOVE_PUNCHING or a == ACT_JUMP_KICK or a == ACT_DIVE
        or a == ACT_GROUND_POUND_LAND or a == ACT_SLIDE_KICK or a == ACT_SLIDE_KICK_SLIDE
        or (a == ACT_GROUND_POUND and m.vel.y < 0)
end

local function coffre_boucle(o)
    local m = gMarioStates[0]
    local dx, dz = m.pos.x - o.oPosX, m.pos.z - o.oPosZ
    local dist = math.sqrt(dx * dx + dz * dz)
    if o.oAction == COFFRE_DORT then
        o.oAngleVelPitch = 0
        if dist < 700 then
            o.oAction, o.oTimer = COFFRE_EVEILLE, 0
            cur_obj_play_sound_2(SOUND_OBJ_BOO_LAUGH_SHORT)
            if not dejaVuCoffre then
                dejaVuCoffre = true
                djui_popup_create("Un coffre au trésor...\nIl vient de bouger ?!", 2)
            end
        end
    elseif o.oAction == COFFRE_EVEILLE then
        -- il claque du couvercle et saute vers Mario, par petits bonds
        local claque = o.oTimer % 14
        o.oAngleVelPitch = claque < 7 and claque * 0x500 or (14 - claque) * 0x500
        if claque == 0 then cur_obj_play_sound_2(SOUND_GENERAL_OPEN_CHEST) end
        o.oFaceAngleYaw = approach_s16_symmetric(o.oFaceAngleYaw, obj_angle_to_object(o, m.marioObj), 0x500)
        local bond = o.oTimer % 24
        if bond < 12 then
            o.oPosY = o.oHomeY + math.sin(bond / 12 * math.pi) * 70
            local nx = o.oPosX + sins(o.oFaceAngleYaw) * 9
            local nz = o.oPosZ + coss(o.oFaceAngleYaw) * 9
            if nx > COFFRE_MUR.x0 and nx < COFFRE_MUR.x1 and nz > COFFRE_MUR.z0 and nz < COFFRE_MUR.z1 then
                o.oPosX, o.oPosZ = nx, nz
            end
        else
            o.oPosY = o.oHomeY
            if bond == 12 then cur_obj_play_sound_2(SOUND_GENERAL_BOX_LANDING) end
        end
        -- un coup le calme ; sinon, de près, il mord
        if dist < 260 and mario_frappe(m) and math.abs(m.pos.y - o.oPosY) < 300 then
            o.oAction, o.oTimer = COFFRE_CALME, 0
            o.oPosY = o.oHomeY
            cur_obj_play_sound_2(SOUND_GENERAL_POUND_WOOD_POST)
            cur_obj_shake_screen(SHAKE_POS_SMALL)
            spawn_mist_particles()
        elseif dist < 230 and m.pos.y < o.oPosY + 160 and m.invincTimer == 0 and m.marioObj.platform ~= o
            and claque >= 4 then
            coffre_mord(m, o)
        end
        if dist > 1400 then o.oAction = COFFRE_DORT end
    elseif o.oAction == COFFRE_CALME then
        -- sonné, il tremble, puis s'ouvre en grand : l'étoile en sort
        o.oAngleVelPitch = 0
        o.oFaceAngleRoll = (o.oTimer < 30) and math.floor(900 * math.sin(o.oTimer * 0.8)) or 0
        if o.oTimer == 10 then djui_popup_create("Le coffre est sonné...", 2) end
        if o.oTimer >= 30 then
            o.oAction, o.oTimer = COFFRE_OUVERT, 0
            cur_obj_play_sound_2(SOUND_GENERAL_OPEN_CHEST)
        end
    elseif o.oAction == COFFRE_OUVERT then
        o.oAngleVelPitch = math.min(0x5800, o.oTimer * 0x700)
        if o.oTimer == 14 then
            spawn_no_exit_star(o.oPosX, o.oPosY + 450, o.oPosZ)
            play_puzzle_jingle()
        end
    end
    load_object_collision_model()
end
local id_bhvCoffre = hook_behavior(nil, OBJ_LIST_SURFACE, true, coffre_init, coffre_boucle, "bhvCachotCoffre")

local function poser_coffre()
    if obj_get_first_with_behavior_id(id_bhvCoffre) ~= nil then return end
    local c = spawn_non_sync_object(id_bhvCoffre, E_COFFRE, COFFRE.x, 0, COFFRE.z, nil)
    if c ~= nil then
        spawn_non_sync_object(id_bhvCouvercle, E_COUVERCLE, COFFRE.x, 150, COFFRE.z - 124, function(o)
            o.parentObj = c
        end)
    end
end

---------------------------------------------------------------------------
-- Le prisonnier (dialogue du Toad, seulement dans le cachot)
---------------------------------------------------------------------------
local DIALOGUE_PRISONNIER = DIALOG_023
local TEXTE_PRISONNIER = "Enfin quelqu'un ! Ca\nfait 64 ans que j'attends\nqu'on vienne me liberer...\nLe coffre, la-bas ? Il est\nvivant. Il mord ! Un bon\ncoup de poing le calme.\nMe liberer ? Non merci,\nje reste. Ici, au moins,\nil n'y a pas de Bowser.\nPour remonter : la corde."
local dialogueActif = false
local function dialogue_prisonnier(dedans)
    if dedans and not dialogueActif then
        dialogueActif = true
        smlua_text_utils_dialog_replace(DIALOGUE_PRISONNIER, 1, 5, 95, 200, TEXTE_PRISONNIER)
    elseif not dedans and dialogueActif then
        dialogueActif = false
        smlua_text_utils_dialog_restore(DIALOGUE_PRISONNIER)
    end
end

---------------------------------------------------------------------------
-- Les sauvegardes d'avant le cachot : l'ancienne salle secrète avait une 2e étoile (8 pièces rouges,
-- bit 6 des étoiles secrètes du château). Elle est effacée une fois par fichier (le cachot n'en a
-- qu'une : la n°5, déjà gardée si on l'avait).
---------------------------------------------------------------------------
local migres = {}
local function migrer_cachot(m)
    local num = get_current_save_file_num()
    if migres[num] then return end
    migres[num] = true
    local cle = "cachot_v1_" .. num
    if mod_storage_load(cle) == "1" then return end
    mod_storage_save(cle, "1")
    local f = num - 1
    if (save_file_get_star_flags(f, -1) & (1 << 6)) ~= 0 then
        save_file_remove_star_flags(f, -1, 1 << 6)
        save_file_do_save(f, true)
        m.numStars = m.numStars - 1
    end
end

---------------------------------------------------------------------------
-- La boucle
---------------------------------------------------------------------------
local corde = false
hook_event(HOOK_MARIO_UPDATE, function(m)
    if m.playerIndex ~= 0 then return end
    local np = gNetworkPlayers[0]
    local niv, zone = np.currLevelNum, np.currAreaIndex
    local dedans = niv == LEVEL_SALLE_SECRETE
    if niv ~= 0 and niv ~= LEVEL_NONE then migrer_cachot(m) end
    dialogue_prisonnier(dedans)
    if dedans then
        poser_coffre()
        -- en haut de la corde : on ressort par la trappe du hall
        if (m.action & ACT_FLAG_ON_POLE) ~= 0 and m.pos.y > CORDE_HAUT and not corde then
            corde = true
            sortieTrappe = true
            warp_to_warpnode(LEVEL_CASTLE, 1, 0, 0x03)
        end
    else
        corde = false
        if trappe ~= nil and niv ~= LEVEL_CASTLE then trappe = nil end
    end
    -- retour dans le hall : Mario saute hors de la trappe, sur l'emblème
    if sortieTrappe and niv == LEVEL_CASTLE and zone == 1 and (m.action & ACT_FLAG_AIR) == 0
        and m.action ~= ACT_CHUTE_TRAPPE then
        sortieTrappe = false
        m.pos.x, m.pos.z = CACHOT_EMBLEME.x, CACHOT_EMBLEME.z
        local y = find_floor_height(m.pos.x, m.pos.y + 300, m.pos.z)
        if y > -10000 then m.pos.y = y end
        m.faceAngle.y = 0
        set_mario_action(m, ACT_JUMP, 0)
        m.vel.y = 48
        play_sound(SOUND_GENERAL_CASTLE_TRAP_OPEN, m.marioObj.header.gfx.cameraToObject)
    end
end)

-- Où est l'emblème (main.lua le règle : SECRET_X, SECRET_Z)
CACHOT_EMBLEME = { x = -1024, z = 717 }

-- Pour les tests (chaque mod a ses propres variables globales ; _G est commun)
_G.CachotTests = {
    coffre = function()
        local o = obj_get_first_with_behavior_id(id_bhvCoffre)
        return o and { x = o.oPosX, y = o.oPosY, z = o.oPosZ, etat = o.oAction } or nil
    end,
    trappe = function() return trappe ~= nil end,
    ouvrir = function() ouvrir_trappe(gMarioStates[0], CACHOT_EMBLEME.x, CACHOT_EMBLEME.z) end,
}
