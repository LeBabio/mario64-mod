-- name: Visite photo du chateau
-- description: Place Mario dans chaque piece du nouveau rez-de-chaussee pour les captures.
local VUES = {
    { "vestibule", 0, 0, -2250, 0x8000 }, { "hall", 0, 0, -3250, 0x8000 }, { "balcon", 0, 600, -5000, 0x0000 },
    { "trone", 0, 0, -5480, 0x8000 }, { "couloir_ouest", -1350, 0, -3075, 0xC000 }, { "salle_a_manger", -1400, 0, -4600, 0xC000 },
    { "cuisine", -2400, 0, -5300, 0xC000 }, { "office", -1500, 0, -5250, 0x8000 }, { "bibliotheque", 1450, 0, -4700, 0x4000 },
    { "salon", 2400, 0, -5250, 0x8000 }, { "trophees", 1675, 0, -5250, 0x8000 }, { "couloir_est", 1350, 0, -3075, 0x4000 },
}
local i, t, debut = 0, 0, 0
hook_event(HOOK_MARIO_UPDATE, function(m)
    if m.playerIndex ~= 0 then return end
    debut = debut + 1
    if debut == 150 then warp_to_level(LEVEL_CASTLE, 1, 0) end
    if debut < 400 then return end
    t = t + 1
    if t == 1 then
        i = i + 1
        local v = VUES[i]
        if v == nil then print("TEST: FIN"); t = -1000000; return end
        m.pos.x, m.pos.y, m.pos.z = v[2], v[3], v[4]
        vec3f_set(m.vel, 0, 0, 0); m.forwardVel = 0; m.faceAngle.y = v[5]
        set_mario_action(m, ACT_IDLE, 0)
        if m.area and m.area.camera then reset_camera(m.area.camera) end
    elseif t == 150 then
        print("CAPTURE " .. VUES[i][1])
    elseif t == 200 then
        t = 0
    end
end)
