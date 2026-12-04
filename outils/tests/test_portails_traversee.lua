-- Test : traversée à la première personne (Grande Galerie du mod chateau-secret).
-- À copier à côté de main.lua dans mods/pistolet-portails/ (même environnement Lua).
local function P(x, y, z) return { x = x, y = y, z = z } end
local t, debut, marche = 0, 0, nil
local function placer(m, x, y, z, yaw) m.pos.x, m.pos.y, m.pos.z = x, y, z; vec3f_set(m.vel,0,0,0); m.forwardVel = 0; m.faceAngle.y = yaw; set_mario_action(m, ACT_IDLE, 0); gFirstPersonCamera.yaw = yaw + 0x8000; gFirstPersonCamera.pitch = 0 end
hook_event(HOOK_MARIO_UPDATE, function(m)
    if m.playerIndex ~= 0 then return end
    debut = debut + 1
    if debut == 150 then warp_to_warpnode(51, 1, 0, 0x09) end
    if debut < 350 or gNetworkPlayers[0].currLevelNum ~= 51 then return end
    t = t + 1
    if marche and (m.action == ACT_IDLE or m.action == ACT_WALKING or m.action == ACT_DECELERATING or m.action == ACT_BRAKING or m.action == ACT_BRAKING_STOP) then
        m.faceAngle.y = marche; gFirstPersonCamera.yaw = marche + 0x8000
        if m.action ~= ACT_WALKING then set_mario_action(m, ACT_WALKING, 0) end; m.forwardVel = 14
    end
    if t == 1 then
        tirer_portail("b", P(0, 250, -1500), P(-1, 0, 0))
        tirer_portail("o", P(-400, 250, -2500), P(0, 0, -1))
        local s = gPlayerSyncTable[0]
        print(string.format("TEST: bleu (%.0f,%.0f,%.0f) orange (%.0f,%.0f,%.0f)", s.bX, s.bY, s.bZ, s.oX, s.oY, s.oZ))
    elseif t == 20 then placer(m, -450, 0, -1500, 0xC000); marche = 0xC000
        print("CAPTURE avant_traversee")
    elseif t > 20 and t < 200 and marche and m.pos.z < -2500 then
        marche = nil
        print(string.format("TEST: traverse ! X=%.0f Y=%.0f Z=%.0f yaw camera=0x%X (attendu ~0x8000 : vue vers le sud)", m.pos.x, m.pos.y, m.pos.z, gFirstPersonCamera.yaw & 0xFFFF))
    elseif t == 200 then
        marche = nil
        print(string.format("TEST: fin X=%.0f Z=%.0f yaw camera=0x%X", m.pos.x, m.pos.z, gFirstPersonCamera.yaw & 0xFFFF))
        print("CAPTURE apres_traversee")
    elseif t == 260 then print("TEST: FIN") end
end)
