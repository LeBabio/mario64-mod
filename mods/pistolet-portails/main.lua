-- name: Pistolet a portails
-- description: Un pistolet a portails inspire de Portal, a la premiere personne.\n\nR (ou X a la manette) : portail bleu\nT (ou Y a la manette) : portail orange\nX + Y : effacer ses portails\n\nAvec la version modifiee du jeu, on voit a travers les portails (et les touches R et T marchent). Avec la version officielle, l'interieur est un vortex colore et on tire avec X / Y.\n\nCommandes : /portails effacer, /portails vue\n\nVisez avec la camera (viseur au centre de l'ecran). Les portails se posent sur les murs, sols et plafonds. L'elan est conserve a la traversee, et il n'y a plus de degats de chute.

---------------------------------------------------------------------------
-- Réglages
---------------------------------------------------------------------------

local DEMI_LARGEUR = 110        -- taille d'un portail (doit correspondre au modèle 3D)
local DEMI_HAUTEUR = 175
local PORTEE       = 9000       -- distance de tir maximale
local DECOLLEMENT  = 3          -- le portail est posé 3 unités devant la surface
local VITESSE_MIN  = 12         -- vitesse minimale à la sortie
local SANS_DEGATS_DE_CHUTE = true
local PREMIERE_PERSONNE = true  -- vue à la première personne (commande /portails vue)

-- Une cinématique est en cours (étoile qui apparaît et vole jusqu'à sa place, etc.) ? À la première
-- personne, la caméra du jeu ne la joue pas : on repasse en vue normale le temps qu'elle dure.
local function cinematique_en_cours(m)
    if m.area ~= nil and m.area.camera ~= nil and m.area.camera.cutscene ~= 0 then return true end
    local o = obj_get_first_with_behavior_id(id_bhvStarSpawnCoordinates)
    while o ~= nil do
        if o.oAction < 3 or (o.oAction == 3 and o.oTimer <= 20) then return true end
        o = obj_get_next_with_same_behavior_id(o)
    end
    for _, id in ipairs({ id_bhvSpawnedStar, id_bhvSpawnedStarNoLevelExit }) do
        o = obj_get_first_with_behavior_id(id)
        while o ~= nil do
            if o.oAction < 3 then return true end
            o = obj_get_next_with_same_behavior_id(o)
        end
    end
    return false
end

-- Touches du clavier (codes du jeu) : R et T. Lues seulement avec la version modifiée du jeu.
local TOUCHE_BLEU   = 0x13      -- R
local TOUCHE_ORANGE = 0x14      -- T
local MOTEUR_PORTAILS = portal_view_supported ~= nil and keyboard_key_down ~= nil

-- Surfaces sur lesquelles un portail ne tient pas
local SURFACES_INTERDITES = {
    [SURFACE_BURNING] = true, [SURFACE_DEATH_PLANE] = true, [SURFACE_INSTANT_WARP_1B] = true,
    [SURFACE_INSTANT_WARP_1C] = true, [SURFACE_INSTANT_WARP_1D] = true, [SURFACE_INSTANT_WARP_1E] = true,
    [SURFACE_VERTICAL_WIND] = true, [SURFACE_HORIZONTAL_WIND] = true, [SURFACE_INSTANT_QUICKSAND] = true,
    [SURFACE_INSTANT_MOVING_QUICKSAND] = true,
}

local MODELES = {
    b = smlua_model_util_get_id("portail_bleu_geo"),
    o = smlua_model_util_get_id("portail_orange_geo"),
}

---------------------------------------------------------------------------
-- Petits outils de vecteurs (tables {x, y, z})
---------------------------------------------------------------------------

local function V(x, y, z) return { x = x, y = y, z = z } end
local function add(a, b) return V(a.x + b.x, a.y + b.y, a.z + b.z) end
local function sub(a, b) return V(a.x - b.x, a.y - b.y, a.z - b.z) end
local function mul(a, k) return V(a.x * k, a.y * k, a.z * k) end
local function dot(a, b) return a.x * b.x + a.y * b.y + a.z * b.z end
local function cross(a, b) return V(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x) end
local function len(a) return math.sqrt(dot(a, a)) end
local function norm(a) local l = len(a); if l < 0.0001 then return V(0, 0, 0) end return mul(a, 1 / l) end

local function angle_s16(rad)
    local a = math.floor(rad * 32768 / math.pi + 0.5) % 65536
    if a >= 32768 then a = a - 65536 end
    return a
end

---------------------------------------------------------------------------
-- Données des portails : partagées en multijoueur par gPlayerSyncTable
-- (un portail = 10 nombres ; préfixe "b" pour bleu, "o" pour orange)
---------------------------------------------------------------------------

local CHAMPS = { "X", "Y", "Z", "NX", "NY", "NZ", "UX", "UY", "UZ" }

local function lieu_actuel()
    local np = gNetworkPlayers[0]
    return np.currLevelNum * 10000 + np.currAreaIndex * 100 + np.currActNum
end

local function lire_portail(i, c)
    local s = gPlayerSyncTable[i]
    if s[c .. "Lieu"] == nil or s[c .. "Lieu"] == 0 then return nil end
    if s[c .. "Lieu"] ~= lieu_actuel() then return nil end
    if gNetworkPlayers[i] == nil or not gNetworkPlayers[i].connected then return nil end
    local p = {
        pos = V(s[c .. "X"], s[c .. "Y"], s[c .. "Z"]),
        n = V(s[c .. "NX"], s[c .. "NY"], s[c .. "NZ"]),
        u = V(s[c .. "UX"], s[c .. "UY"], s[c .. "UZ"]),
        version = s[c .. "Version"] or 0,
    }
    p.r = cross(p.u, p.n)
    return p
end

local function ecrire_portail(c, p)
    local s = gPlayerSyncTable[0]
    s[c .. "X"], s[c .. "Y"], s[c .. "Z"] = p.pos.x, p.pos.y, p.pos.z
    s[c .. "NX"], s[c .. "NY"], s[c .. "NZ"] = p.n.x, p.n.y, p.n.z
    s[c .. "UX"], s[c .. "UY"], s[c .. "UZ"] = p.u.x, p.u.y, p.u.z
    s[c .. "Version"] = (s[c .. "Version"] or 0) + 1
    s[c .. "Lieu"] = lieu_actuel()
end

function effacer_portails()
    gPlayerSyncTable[0].bLieu = 0
    gPlayerSyncTable[0].oLieu = 0
end

---------------------------------------------------------------------------
-- Pose d'un portail
---------------------------------------------------------------------------

-- Vérifie qu'un point de l'ovale repose bien sur une surface plane, alignée avec le portail.
local function point_sur_surface(centre, n, decal)
    local depart = add(add(centre, decal), mul(n, 30))
    local info = collision_find_surface_on_ray(depart.x, depart.y, depart.z, -n.x * 60, -n.y * 60, -n.z * 60)
    if info == nil or info.surface == nil then return false end
    local sn = info.surface.normal
    return dot(V(sn.x, sn.y, sn.z), n) > 0.95 and info.surface.object == nil
end

-- L'ovale tient-il entièrement sur la surface ? On teste le bord à 8 endroits.
local function ovale_tient(centre, n, u, r)
    for i = 0, 7 do
        local a = i * math.pi / 4
        local d = add(mul(r, DEMI_LARGEUR * 0.95 * math.cos(a)), mul(u, DEMI_HAUTEUR * 0.95 * math.sin(a)))
        if not point_sur_surface(centre, n, d) then return false end
    end
    return point_sur_surface(centre, n, V(0, 0, 0))
end

-- Comme dans Portal : si le portail dépasse d'un bord, on essaie de le décaler pour qu'il tienne.
local function ajuster(centre, n, u, r)
    if ovale_tient(centre, n, u, r) then return centre end
    for _, pas in ipairs({ 40, 80, 120, 160 }) do
        for _, dir in ipairs({ u, mul(u, -1), r, mul(r, -1), add(u, r), add(u, mul(r, -1)), sub(mul(u, -1), r), add(mul(u, -1), r) }) do
            local essai = add(centre, mul(norm(dir), pas))
            if ovale_tient(essai, n, u, r) then return essai end
        end
    end
    return nil
end

local function effet(pos, reussi, couleur)
    if reussi then
        spawn_non_sync_object(id_bhvSparkleSpawn, E_MODEL_NONE, pos.x, pos.y, pos.z, nil)
    else
        spawn_non_sync_object(id_bhvWhitePuffExplosion, E_MODEL_WHITE_PUFF, pos.x, pos.y, pos.z, nil)
    end
end

-- Tire un portail ("b" ou "o") depuis `origine` dans la direction `dir` (normalisée).
-- Renvoie true si le portail a été posé.
function tirer_portail(c, origine, dir)
    local m = gMarioStates[0]
    local info = collision_find_surface_on_ray(origine.x, origine.y, origine.z, dir.x * PORTEE, dir.y * PORTEE, dir.z * PORTEE)
    if info == nil or info.surface == nil then
        play_sound(SOUND_MENU_CAMERA_BUZZ, m.marioObj.header.gfx.cameraToObject)
        return false
    end
    local s = info.surface
    local impact = V(info.hitPos.x, info.hitPos.y, info.hitPos.z)
    local n = norm(V(s.normal.x, s.normal.y, s.normal.z))
    if SURFACES_INTERDITES[s.type] or s.object ~= nil then
        effet(impact, false); play_sound(SOUND_MENU_CAMERA_BUZZ, m.marioObj.header.gfx.cameraToObject)
        return false
    end

    -- Le haut du portail : la verticale projetée sur la surface (murs et pentes),
    -- ou la direction du tir pour les sols et plafonds (comme dans Portal).
    local u
    if math.abs(n.y) < 0.95 then
        u = norm(sub(V(0, 1, 0), mul(n, n.y)))
    else
        u = norm(V(dir.x, 0, dir.z))
        if len(u) < 0.5 then u = V(math.sin(m.faceAngle.y * math.pi / 32768), 0, math.cos(m.faceAngle.y * math.pi / 32768)) end
        if n.y < 0 then u = mul(u, -1) end
    end
    local r = cross(u, n)

    local centre = ajuster(impact, n, u, r)
    if centre == nil then
        effet(impact, false); play_sound(SOUND_MENU_CAMERA_BUZZ, m.marioObj.header.gfx.cameraToObject)
        return false
    end
    centre = add(centre, mul(n, DECOLLEMENT))

    -- Ne pas chevaucher l'autre portail
    local autre = lire_portail(0, c == "b" and "o" or "b")
    if autre ~= nil and dot(autre.n, n) > 0.95 and len(sub(autre.pos, centre)) < DEMI_HAUTEUR * 2 then
        effet(impact, false); play_sound(SOUND_MENU_CAMERA_BUZZ, m.marioObj.header.gfx.cameraToObject)
        return false
    end

    ecrire_portail(c, { pos = centre, n = n, u = u })
    effet(centre, true)
    play_sound(c == "b" and SOUND_GENERAL_COIN_SPURT or SOUND_GENERAL_COIN_SPURT_2, m.marioObj.header.gfx.cameraToObject)
    return true
end

-- Direction du viseur : celle de la caméra, depuis la caméra (le viseur est au centre de l'écran).
local function viser()
    local m = gMarioStates[0]
    local pos = V(gLakituState.curPos.x, gLakituState.curPos.y, gLakituState.curPos.z)
    local foc = V(gLakituState.curFocus.x, gLakituState.curFocus.y, gLakituState.curFocus.z)
    local dir = norm(sub(foc, pos))
    -- On part du point de la ligne de visée le plus proche de Mario, pour ne pas
    -- toucher un mur situé entre la caméra et lui.
    local tete = V(m.pos.x, m.pos.y + 120, m.pos.z)
    local t = math.max(0, dot(sub(tete, pos), dir))
    return add(pos, mul(dir, t)), dir
end

---------------------------------------------------------------------------
-- Traversée
---------------------------------------------------------------------------

-- Passe un vecteur du repère du portail d'entrée à celui de sortie : on entre par la face
-- avant de A et on ressort par la face avant de B, sans inverser la gauche et la droite.
local function convertir(v, a, b)
    local x, y, z = dot(v, a.r), dot(v, a.u), dot(v, a.n)
    return add(add(mul(b.r, -x), mul(b.u, y)), mul(b.n, -z))
end

local function dans_ovale(p, pt)
    local d = sub(pt, p.pos)
    local x, y = dot(d, p.r) / DEMI_LARGEUR, dot(d, p.u) / DEMI_HAUTEUR
    return x * x + y * y <= 1, dot(d, p.n)
end

local attente = 0          -- images pendant lesquelles on ne retraverse pas
local derniereSortie = nil

local function traverser(m, a, b)
    -- Vitesse d'entrée
    local v = V(m.vel.x, m.vel.y, m.vel.z)
    if (m.action & ACT_FLAG_AIR) == 0 then
        v = V(m.forwardVel * math.sin(m.faceAngle.y * math.pi / 32768), m.vel.y, m.forwardVel * math.cos(m.faceAngle.y * math.pi / 32768))
    end
    -- On entre au moins à VITESSE_MIN vers l'intérieur du portail
    local vn = dot(v, a.n)
    if vn > -VITESSE_MIN then v = add(v, mul(a.n, -VITESSE_MIN - vn)) end
    local sortie = convertir(v, a, b)
    local regard = convertir(V(math.sin(m.faceAngle.y * math.pi / 32768), 0, math.cos(m.faceAngle.y * math.pi / 32768)), a, b)

    -- Position de sortie : Mario mesure ~160, son centre est 80 au-dessus de ses pieds
    local pieds
    if b.n.y > 0.7 then
        pieds = add(b.pos, V(0, 10, 0))                       -- portail au sol
    elseif b.n.y < -0.7 then
        pieds = add(b.pos, V(0, -175, 0))                     -- portail au plafond
    else
        pieds = add(add(b.pos, mul(b.n, 70)), V(0, -80, 0))   -- portail au mur
        local sol = find_floor_height(pieds.x, pieds.y + 100, pieds.z)
        if sol > pieds.y - 100 and sol <= pieds.y + 100 then pieds.y = math.max(pieds.y, sol) end
    end

    m.pos.x, m.pos.y, m.pos.z = pieds.x, pieds.y, pieds.z
    local horiz = math.sqrt(sortie.x * sortie.x + sortie.z * sortie.z)
    if horiz > 1 then
        m.faceAngle.y = atan2s(sortie.z, sortie.x)
    elseif len(V(regard.x, 0, regard.z)) > 0.1 then
        m.faceAngle.y = atan2s(regard.z, regard.x)
    end

    local auSol = (b.n.y < 0.7 and b.n.y > -0.7) and math.abs(sortie.y) < 4 and (m.pos.y - find_floor_height(m.pos.x, m.pos.y + 50, m.pos.z)) < 5
    if auSol then
        set_mario_action(m, ACT_WALKING, 0)
        m.forwardVel = math.min(horiz, 48)
        vec3f_set(m.vel, sortie.x, 0, sortie.z)
    else
        set_mario_action(m, ACT_FREEFALL, 0)
        m.forwardVel = horiz
        vec3f_set(m.vel, sortie.x, sortie.y, sortie.z)
    end
    -- À la première personne, la vue tourne avec le portail (comme dans Portal)
    if gFirstPersonCamera.enabled then
        local y, p = gFirstPersonCamera.yaw, gFirstPersonCamera.pitch
        local vue = V(-coss(p) * sins(y), -sins(p), -coss(p) * coss(y))
        local nv = convertir(vue, a, b)
        gFirstPersonCamera.pitch = angle_s16(math.asin(math.max(-1, math.min(1, -nv.y))))
        if math.abs(nv.x) + math.abs(nv.z) > 0.001 then
            gFirstPersonCamera.yaw = atan2s(-nv.z, -nv.x)
        end
        if horiz <= 1 then m.faceAngle.y = gFirstPersonCamera.yaw + 0x8000 end
    end

    m.peakHeight = m.pos.y
    attente = 10
    derniereSortie = b
    play_sound(SOUND_GENERAL_VANISH_SFX, m.marioObj.header.gfx.cameraToObject)
    spawn_non_sync_object(id_bhvSparkleSpawn, E_MODEL_NONE, b.pos.x, b.pos.y, b.pos.z, nil)
end

local function verifier_traversee(m)
    if attente > 0 then attente = attente - 1; return end
    if (m.action & ACT_FLAG_INTANGIBLE) ~= 0 then return end
    local points = { V(m.pos.x, m.pos.y + 20, m.pos.z), V(m.pos.x, m.pos.y + 80, m.pos.z), V(m.pos.x, m.pos.y + 140, m.pos.z) }
    local regard = V(math.sin(m.faceAngle.y * math.pi / 32768), 0, math.cos(m.faceAngle.y * math.pi / 32768))
    for i = 0, MAX_PLAYERS - 1 do
        local b, o = lire_portail(i, "b"), lire_portail(i, "o")
        if b ~= nil and o ~= nil then
            for _, paire in ipairs({ { b, o }, { o, b } }) do
                local a, sortie = paire[1], paire[2]
                local v = V(m.vel.x, m.vel.y, m.vel.z)
                local versA = dot(v, a.n) < -1 or (dot(regard, a.n) < -0.3 and m.forwardVel > 2)
                for _, pt in ipairs(points) do
                    local dedans, d = dans_ovale(a, pt)
                    -- Mur : Mario est arrêté à ~50 du mur, on déclenche à moins de 65.
                    -- Sol : ses pieds touchent la surface.
                    local proche = (math.abs(a.n.y) < 0.7 and d < 65 and d > -60) or (math.abs(a.n.y) >= 0.7 and d < 25 and d > -60)
                    if dedans and proche and (versA or a.n.y > 0.7) then
                        traverser(m, a, sortie)
                        return
                    end
                end
            end
        end
    end
end

---------------------------------------------------------------------------
-- Affichage des portails (objets locaux, recréés depuis les données partagées)
---------------------------------------------------------------------------

local visuels = {}   -- visuels[i .. c] = { obj, version }

local function orienter(o, p)
    -- Le modèle est dans le plan XY, tourné vers +Z. Rotation du jeu : Z puis X puis Y.
    local pitch = math.asin(math.max(-1, math.min(1, -p.n.y)))
    local yaw
    if math.abs(p.n.y) < 0.99 then
        yaw = math.atan(p.n.x, p.n.z)
    elseif p.n.y > 0 then
        yaw = math.atan(-p.u.x, -p.u.z)
    else
        yaw = math.atan(p.u.x, p.u.z)
    end
    o.oFaceAnglePitch = angle_s16(pitch)
    o.oFaceAngleYaw = angle_s16(yaw)
    o.oFaceAngleRoll = 0
    o.oMoveAnglePitch, o.oMoveAngleYaw = o.oFaceAnglePitch, o.oFaceAngleYaw
end

local function bhv_portail_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    o.oTimer = 0
    obj_scale(o, 0.05)
end

local function bhv_portail_loop(o)
    -- Ouverture rapide, puis légère pulsation
    local t = o.oTimer
    if t < 8 then
        obj_scale(o, 0.15 + 0.85 * t / 8)
    else
        obj_scale(o, 1 + 0.02 * math.sin(t * 0.15))
    end
end

local id_bhvPortail = hook_behavior(nil, OBJ_LIST_LEVEL, true, bhv_portail_init, bhv_portail_loop)

local function mettre_a_jour_visuels()
    for i = 0, MAX_PLAYERS - 1 do
        for _, c in ipairs({ "b", "o" }) do
            local cle = i .. c
            local p = lire_portail(i, c)
            local v = visuels[cle]
            if p == nil then
                if v ~= nil then obj_mark_for_deletion(v.obj); visuels[cle] = nil end
            elseif v == nil or v.version ~= p.version then
                if v ~= nil then obj_mark_for_deletion(v.obj) end
                local o = spawn_non_sync_object(id_bhvPortail, MODELES[c], p.pos.x, p.pos.y, p.pos.z, function(o) orienter(o, p) end)
                visuels[cle] = o and { obj = o, version = p.version } or nil
            end
        end
    end
end

---------------------------------------------------------------------------
-- Boucle et commandes
---------------------------------------------------------------------------

local dernierLieu = -1
toucheBleuAvant, toucheOrangeAvant = false, false

-- Transmet nos deux portails au moteur, qui dessine dans chacun la vue de l'autre.
local function envoyer_au_moteur()
    if not MOTEUR_PORTAILS then return end
    for index, c in ipairs({ "b", "o" }) do
        local p = lire_portail(0, c)
        if p ~= nil then
            portal_view_set(index - 1, true, p.pos.x, p.pos.y, p.pos.z, p.n.x, p.n.y, p.n.z, p.u.x, p.u.y, p.u.z,
                DEMI_LARGEUR * 0.9, DEMI_HAUTEUR * 0.9)
        else
            portal_view_set(index - 1, false, 0, 0, 0, 0, 0, 1, 0, 1, 0, 1, 1)
        end
    end
end

hook_event(HOOK_ON_WARP, function()
    visuels = {}   -- les objets ont été détruits avec l'ancienne zone
end)

hook_event(HOOK_MARIO_UPDATE, function(m)
    if m.playerIndex ~= 0 then return end

    -- Les portails disparaissent quand on change de niveau ou de zone
    local lieu = lieu_actuel()
    if lieu ~= dernierLieu then
        if dernierLieu ~= -1 then effacer_portails() end
        dernierLieu = lieu
        visuels = {}
    end


    local appuye = m.controller.buttonPressed
    local tenu = m.controller.buttonDown
    -- Tir : touches R et T du clavier (version modifiée du jeu), ou X / Y à la manette.
    -- Les clics de la souris ne tirent pas.
    local bleu = (appuye & X_BUTTON) ~= 0
    local orange = (appuye & Y_BUTTON) ~= 0
    if MOTEUR_PORTAILS and not is_game_paused() then
        local r, t = keyboard_key_down(TOUCHE_BLEU), keyboard_key_down(TOUCHE_ORANGE)
        bleu = bleu or (r and not toucheBleuAvant)
        orange = orange or (t and not toucheOrangeAvant)
        toucheBleuAvant, toucheOrangeAvant = r, t
    end
    if (tenu & X_BUTTON) ~= 0 and (tenu & Y_BUTTON) ~= 0 and ((appuye & X_BUTTON) ~= 0 or (appuye & Y_BUTTON) ~= 0) then
        effacer_portails()
        play_sound(SOUND_GENERAL_VANISH_SFX, m.marioObj.header.gfx.cameraToObject)
    elseif bleu then
        local o, d = viser(); tirer_portail("b", o, d)
    elseif orange then
        local o, d = viser(); tirer_portail("o", o, d)
    end

    verifier_traversee(m)

    -- Bottes de saut longue distance : pas de dégâts de chute
    if SANS_DEGATS_DE_CHUTE and (m.action & ACT_FLAG_AIR) ~= 0 and m.vel.y < 0 then
        m.peakHeight = math.min(m.peakHeight, m.pos.y + 1000)
    end
end)

hook_event(HOOK_UPDATE, function()
    mettre_a_jour_visuels()
    envoyer_au_moteur()
end)

-- Viseur au centre de l'écran : crochet gauche bleu, crochet droit orange (pleins si posés)
hook_event(HOOK_ON_HUD_RENDER, function()
    djui_hud_set_resolution(RESOLUTION_N64)
    local cx = djui_hud_get_screen_width() / 2
    local cy = djui_hud_get_screen_height() / 2
    djui_hud_set_color(255, 255, 255, 200)
    djui_hud_render_rect(cx - 1, cy - 1, 2, 2)
    local b, o = lire_portail(0, "b") ~= nil, lire_portail(0, "o") ~= nil
    djui_hud_set_color(40, 140, 255, b and 255 or 110)
    djui_hud_render_rect(cx - 9, cy - 6, 2, 12)
    djui_hud_render_rect(cx - 9, cy - 6, 4, 2)
    djui_hud_render_rect(cx - 9, cy + 4, 4, 2)
    djui_hud_set_color(255, 140, 20, o and 255 or 110)
    djui_hud_render_rect(cx + 7, cy - 6, 2, 12)
    djui_hud_render_rect(cx + 5, cy - 6, 4, 2)
    djui_hud_render_rect(cx + 5, cy + 4, 4, 2)
end)

hook_chat_command("portails", "[effacer|vue] Efface vos portails, ou bascule premiere / troisieme personne", function(msg)
    if msg == "vue" then
        PREMIERE_PERSONNE = not PREMIERE_PERSONNE
        djui_chat_message_create(PREMIERE_PERSONNE and "Vue a la premiere personne." or "Vue a la troisieme personne.")
        return true
    end
    effacer_portails()
    djui_chat_message_create("Portails effaces.")
    return true
end)

-- Vue à la première personne, sauf pendant les cinématiques (apparition d'une étoile...).
-- C'est fait à chaque image du jeu : pendant une cinématique, le jeu fige Mario et les crochets
-- de mise à jour de Mario ne sont plus appelés.
hook_event(HOOK_UPDATE, function()
    local m = gMarioStates[0]
    local voulu = PREMIERE_PERSONNE and not cinematique_en_cours(m)
    if voulu ~= gFirstPersonCamera.enabled then
        set_first_person_enabled(voulu)
    end
end)
