-- A copier DANS le dossier mods/pistolet-portails (meme environnement Lua que main.lua). Necessite aussi le mod chateau-secret (test dans la Grande Galerie).
-- Test automatique (copie de test uniquement) : même environnement que main.lua
local function log(s) print("TEST: " .. s) end
local function P(x, y, z) return { x = x, y = y, z = z } end
local t, etape, debut = 0, 0, 0
local marche = nil
local suivi = nil
local function placer(m, x, y, z, yaw, act)
    m.pos.x, m.pos.y, m.pos.z = x, y, z; vec3f_set(m.vel, 0, 0, 0); m.forwardVel = 0; m.faceAngle.y = yaw
    set_mario_action(m, act or ACT_IDLE, 0)
end
hook_event(HOOK_MARIO_UPDATE, function(m)
    if m.playerIndex ~= 0 then return end
    debut = debut + 1
    if debut == 150 then warp_to_warpnode(51, 1, 0, 0x09) end
    if debut < 350 or gNetworkPlayers[0].currLevelNum ~= 51 then return end
    t = t + 1
    if marche and (m.action == ACT_IDLE or m.action == ACT_WALKING or m.action == ACT_DECELERATING or m.action == ACT_BRAKING or m.action == ACT_BRAKING_STOP) then
        m.faceAngle.y = marche; if m.action ~= ACT_WALKING then set_mario_action(m, ACT_WALKING, 0) end; m.forwardVel = 14
    end
    if suivi and t % 3 == 0 then
        log(string.format("  t=%d X=%.0f Y=%.0f Z=%.0f vit=%.0f vy=%.0f act=0x%X", t, m.pos.x, m.pos.y, m.pos.z, m.forwardVel, m.vel.y, m.action))
    end
    if t == 1 then
        log("ETAPE tir bleu sur le mur ouest : " .. tostring(tirer_portail("b", P(0, 250, -1500), P(-1, 0, 0))))
        log("ETAPE tir orange sur le mur est : " .. tostring(tirer_portail("o", P(0, 250, -1500), P(1, 0, 0))))
        local s = gPlayerSyncTable[0]
        log(string.format("  bleu  pos=(%.0f,%.0f,%.0f) n=(%.2f,%.2f,%.2f)", s.bX, s.bY, s.bZ, s.bNX, s.bNY, s.bNZ))
        log(string.format("  orange pos=(%.0f,%.0f,%.0f) n=(%.2f,%.2f,%.2f)", s.oX, s.oY, s.oZ, s.oNX, s.oNY, s.oNZ))
        log("ETAPE refus sur la face d'une colonne (trop petite) : " .. tostring(tirer_portail("b", P(-400, 300, -300), P(-1, 0, 0)) == false and "refuse comme prevu" or "POSE (anormal)"))
    elseif t == 60 then
        placer(m, -350, 0, -1500, 0x8000 + 0x4000)   -- face au mur ouest
        print("CAPTURE portail_bleu")
    elseif t == 100 then
        placer(m, 350, 0, -1500, 0x4000)           -- face au mur est
        print("CAPTURE portail_orange")
    elseif t == 140 then
        log("ETAPE marcher dans le portail bleu")
        placer(m, -450, 0, -1500, 0xC000); marche = 0xC000; suivi = true
    elseif t == 200 then
        marche = nil; suivi = nil
        log(string.format("  resultat : X=%.0f Z=%.0f (attendu : X > 500, cote est)", m.pos.x, m.pos.z))
        log(m.pos.x > 500 and "OK traversee bleu -> orange" or "ECHEC traversee")
    elseif t == 220 then
        log("ETAPE portail bleu au sol, puis chute dedans (catapultage par le mur est)")
        log("  tir au sol : " .. tostring(tirer_portail("b", P(0, 600, -2500), P(0, -1, 0))))
        local s = gPlayerSyncTable[0]
        log(string.format("  bleu  pos=(%.0f,%.0f,%.0f) n=(%.2f,%.2f,%.2f) haut=(%.2f,%.2f,%.2f)", s.bX, s.bY, s.bZ, s.bNX, s.bNY, s.bNZ, s.bUX, s.bUY, s.bUZ))
    elseif t == 260 then
        print("CAPTURE portail_sol_a")
    elseif t == 280 then
        placer(m, 0, 1000, -2500, 0, ACT_FREEFALL); suivi = true
    elseif t == 340 then
        print("CAPTURE catapulte")
    elseif t == 380 then
        suivi = nil
        log(string.format("  resultat : X=%.0f Y=%.0f (attendu : sorti du mur est, X < 800, projete vers l'ouest)", m.pos.x, m.pos.y))
    elseif t == 400 then
        log("ETAPE effacer")
        effacer_portails()
    elseif t == 420 then
        log("  apres effacement : bLieu=" .. tostring(gPlayerSyncTable[0].bLieu) .. " oLieu=" .. tostring(gPlayerSyncTable[0].oLieu))
        log("FIN"); print("TEST: FIN")
    end
end)
