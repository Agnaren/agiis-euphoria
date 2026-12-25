-- Offline PR #2 regression tests. The runner inserts the real script at the marker.
local data, callbacks, calls, replies = {}, {}, {}, {}
local function ignore() end
local function no() return false end
local function storeValue(k, v) data[k] = v end
local logTo = ignore
local vise = {
    storage = {get = function(k) return data[k] end, set = storeValue, remove = function(k) data[k] = nil end},
    native = {available = no, call = function(name, sig, ...)
        calls[name] = table.pack(...)
        if replies[name] then return replies[name](...) end
        return false
    end},
    input = {is_down = no, just_pressed = no, is_key_down = no},
    -- VISE runs every handler of a script, each on its own. A new start of the script begins a new list.
    on_tick = function(fn)
        if callbacks.sealed or not callbacks.ticks then callbacks.ticks, callbacks.sealed = {}, nil end
        local ticks = callbacks.ticks
        table.insert(ticks, fn)
        callbacks.tick = function(dt) for _, f in ticks do f(dt) end end
    end,
    on_unload = function(fn) callbacks.unload, callbacks.sealed = fn, true end,
    ui = {on_hud = function(fn) callbacks.hud = fn end, on_menu = function(fn) callbacks.menu = fn end},
}
-- The mod carries on after an error in its update. The tests don't, unless they set callbacks.trouble.
setmetatable(vise, {
    __index = function(_, k)
        return if k ~= "log" then nil else function(msg)
            if not callbacks.trouble and string.find(msg, "an update failed", 1, true) then error(msg, 0) end
            return logTo(msg)
        end
    end,
    __newindex = function(self, k, v)
        if k == "log" then logTo = v else rawset(self, k, v) end
    end,
})
-- Translate VISE's library root to the Luau CLI's path relative to this harness.
local cliRequire = require
local function require(name)
    if name == "agiis_euphoria_reactions" or name == "agiis_euphoria_compat" then
        return cliRequire("./lib/" .. name)
    end
    error("Simulated missing UI kit")
end
-- INSERT SCRIPT
local passed = 0
local function check(label, cond)
    assert(cond, label)
    passed += 1
    print("PASS", label)
end
local h = string.rep("x", 16)
replies["ENTITY::GET_ENTITY_COORDS"] = function() return 0,0,1 end
check("VISE callback registration", callbacks.tick and callbacks.unload and callbacks.hud and callbacks.menu)
check("Save tab works without the UI kit", M.save_tab > 0 and M.specs[M.save_tab] ~= nil)
local t = {handle=h, rag_until=0, free_until=-1, sn_cap=-1, base_max=200, owned_max=200, extra=0, buffer=0, limp=0, wounds=0, hs=0, hs_t=-9, gs=0}
S.tracked[h], S.count, S.now = t, 1, 20
check("Rejected ragdoll can retry", not N.ragdoll(h, 1, 100, 12000) and t.rag_until == 0)
replies["PED::_REQUEST_RAGDOLL_FOR_PED"] = function() return true end
check("Accepted ragdoll sets the hold timer", N.ragdoll(h, 1, 100, 12000) and t.rag_until == 32)
local height = 5
replies["ENTITY::GET_ENTITY_HEIGHT_ABOVE_GROUND"] = function() return height end
T.measure(t)
check("Ignore high initial height", t.stand_h == nil)
height, t.fall_air = 1, true
T.measure(t)
check("Ignore height mid-fall", t.stand_h == nil)
t.fall_air = false
T.measure(t)
check("Record normal height", t.stand_h == 1)
local vel = "ENTITY::SET_ENTITY_VELOCITY"
replies["ENTITY::GET_ENTITY_VELOCITY"] = function() return 0/0, 1, 3 end
P.clamp({handle=h,max_h=1,max_up=1})
check("Reject NaN velocity", calls[vel] == nil)
replies["ENTITY::GET_ENTITY_VELOCITY"] = function() return 0, 0, 3 end
P.clamp({handle=h,max_h=-2,max_up=1})
check("Clamp vertical speed without division by zero", calls[vel][2]==0 and calls[vel][3]==0 and calls[vel][4]==1)
P.queue(h, 4, 2, 1, 10, 2, 1)
t.sn_cap = S.now + 2
P.queue(h, 2, 1, 1, 10, 2, 1)
local push = S.pushes[1]
check("Sniper cap cancels an existing push", push.sn and push.pushed and push.fx==0 and push.fy==0 and push.fz==0)
P.release(h)
do
    local force, bone = "ENTITY::APPLY_FORCE_TO_ENTITY_CENTER_OF_MASS", "ENTITY::APPLY_FORCE_TO_ENTITY"
    for _, bad in {0/0, math.huge, -math.huge, 1e45} do
        calls[vel], calls[force], calls[bone] = nil, nil, nil
        replies["ENTITY::GET_ENTITY_VELOCITY"] = function() return 5, bad, 4 end
        P.clamp({handle=h,max_h=1,max_up=1})
        P.queue(h, bad, 3, 4, 1, 1, 2)
        P.queue(h, 1, 2, 3, 1, bad, 2)
        P.queue(h, 1, 2, 3, 1, 1, bad)
        N.push(h, 1, 1, bad)
        N.push_bone(h, 5, bad, 1, 2)
        check("Invalid float blocked: "..tostring(bad), not calls[vel] and not calls[force] and not calls[bone] and #S.pushes == 0)
    end
    replies["ENTITY::GET_ENTITY_VELOCITY"] = function() return 3,4,-2 end
    P.clamp({handle=h,max_h=2.5,max_up=1})
    check("Clamp preserves direction and downward speed", calls[vel][2]==1.5 and calls[vel][3]==2 and calls[vel][4]==-2)
    calls[vel] = nil
    P.clamp({handle=h,max_h=1,max_up=math.huge})
    check("Invalid cap does not write velocity", not calls[vel])
    P.queue(h, 0, 0, 0, -3, -2, 1)
    check("Negative caps become zero", S.pushes[1].max_h==0 and S.pushes[1].max_up==0)
    P.release(h)
    local ray = "SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE"
    calls[ray] = nil
    F.ray(h, 0,0,1, 0,0,1,19)
    F.ray(h, 0,0,1, math.huge,0,1,19)
    check("Skip zero-length and invalid ray tests", not calls[ray])
end
cfg.blood_on, cfg.face_blood = true, true
t.face, t.face_shown = 0.95, 0.95
B.face(t, 0.1, 0.5)
check("Lighter hit retains heavier bruises", t.face == 0.95)
local hp = 1
replies["ENTITY::GET_ENTITY_HEALTH"] = function() return hp end
replies["ENTITY::SET_ENTITY_HEALTH"] = function(_, v) hp = v end
local collapse = W.collapse
local collapsed = false
W.collapse = function() collapsed = true end
cfg.bleed_on, cfg.bleed_speed, cfg.bleed_trails = true, 1, false
t.live, t.bleed_fast, t.bleed_slow, t.bleed_acc, t.state = false, 0.1, 0, 0, "stun"
B.bleed(t, 1)
check("Bleed-out with no buffer", hp == 0 and collapsed)
W.collapse = collapse
local holdDown, stop, silence, control = W.hold_down, Fx.stop, W.silence, W.take_control
W.hold_down, Fx.stop, W.silence, W.take_control = ignore, ignore, ignore, ignore
t.buffer, t.dir_x, t.dir_y = 100000, 0, 1
W.start_ko(t, "fist", "test", true)
check("Fatal KO uses the 5% hold", hp == 100010 and t.ko_dies and not t.live)
W.start_ko(t, "fist", "test", false)
check("Ordinary KO retains 25% health", hp == 100050 and t.live)
Fx.stop, W.silence, W.take_control = stop, silence, control
S.player, S.shot_t, S.gun = string.rep("p",16), S.now, 1
local oldDist, oldTrack, oldMod = N.dist, T.track, Wp.set_mod
local observedMax, observedHP, observedMod
N.dist = function() return 2 end
T.track = function()
    observedMax, observedHP = calls["ENTITY::SET_ENTITY_MAX_HEALTH"][2], hp
end
Wp.set_mod = function(_, value) observedMod = value end
replies["PED::GET_PED_SOURCE_OF_DEATH"] = function() return S.player end
local maxHP, refuseReset = 100200, false
t.owned_max = maxHP
replies["ENTITY::DOES_ENTITY_EXIST"] = function() return true end
replies["ENTITY::GET_ENTITY_MAX_HEALTH"] = function() return maxHP end
local function writeMax(_, v)
    if not refuseReset then maxHP = v end
end
replies["ENTITY::SET_ENTITY_MAX_HEALTH"] = writeMax
replies["PED::SET_PED_MAX_HEALTH"] = writeMax
cfg.revive_on, cfg.survive_chance, t.gmod = true, 10, true
local revived = T.revive(h, t)
check("Revival restores base HP before tracking", revived and observedMax == 200 and observedHP == 200)
check("Revival resets the weapon modifier", observedMod == 1)
N.dist, T.track, Wp.set_mod, W.hold_down = oldDist, oldTrack, oldMod, holdDown
-- Exercise the real T.track and T.revive in a loop, including bonus health.
do
    local oldRise, oldDown = W.start_rise, W.start_downed
    W.start_rise, W.start_downed = ignore, ignore
    N.dist = function() return 2 end
    replies["PED::IS_PED_HUMAN"] = function() return true end
    cfg.kill_anyone, cfg.guard_on, cfg.tough_on = false, false, true
    cfg.tough_chance, cfg.tough_min, cfg.tough_max, cfg.death_buffer = 1, 1.5, 1.5, 100000
    T.track(h)
    for i=1,3 do
        S.now += 61
        S.shot_t, hp = S.now, 0
        check("Repeated revive "..i.." applies a single toughness bonus and buffer",
            T.revive(h, S.tracked[h]) and S.tracked[h].base_max == 200 and S.count == 1
            and hp == 100300 and maxHP == 100300)
    end
    S.now += 61
    S.shot_t, hp, refuseReset = S.now, 0, true
    check("Refused health reset defers retracking", T.revive(h, S.tracked[h])
        and T.cleanup[h] and not S.tracked[h] and hp == 200 and maxHP == 100300)
    T.track(h)
    check("No stacking while reset is pending", not S.tracked[h] and maxHP == 100300)
    refuseReset = false
    T.retry_cleanup(true)
    check("Successful retry removes the old buffer", not T.cleanup[h] and maxHP == 200 and hp == 200)
    T.track(h)
    T.forget(S.tracked[h], true)
    check("Untracking restores original maximum", hp == 200 and maxHP == 200 and S.count == 0)
    -- The next fixture represents another ped after the previous one despawned.
    replies["ENTITY::DOES_ENTITY_EXIST"] = no
    T.sweep_holds()
    replies["ENTITY::DOES_ENTITY_EXIST"] = function() return true end
    maxHP, hp = 5000, 4100
    T.track(h)
    check("Foreign high health is never overwritten with a guessed base", maxHP == 5000 and hp == 4100 and S.tracked[h].buffer == 0)
    T.forget(S.tracked[h], true)
    replies["ENTITY::DOES_ENTITY_EXIST"] = no
    S.real += 3
    T.sweep_holds()
    replies["ENTITY::DOES_ENTITY_EXIST"] = function() return true end
    S.now += 61
    S.shot_t, S.gt_last, hp = S.now, 100, 0
    replies["PED::GET_PED_TIME_OF_DEATH"] = function() return 99 end
    check("Untracked revival preserves a custom maximum", T.revive(h, nil) and maxHP == 5000 and S.tracked[h].base_max == 5000)
    T.forget(S.tracked[h], true)
    maxHP, hp = 200, 200
    refuseReset = true
    check("Reject a missing maximum increase", not T.try_buffer(h,200,200,100000) and hp == 200)
    refuseReset = false
    check("Reject integer overflow", not T.try_buffer(h,200,200,2147483647) and maxHP == 200)
    W.start_rise, W.start_downed, N.dist = oldRise, oldDown, oldDist
end
local status = 1
replies["SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE"] = function() return 1 end
replies["SHAPETEST::GET_SHAPE_TEST_RESULT"] = function(_, hit, pos, normal)
    buffer.writeu8(hit, 0, 1)
    buffer.writef32(normal, 16, 1)
    return status
end
check("Pending ray result ignored", not F.ray(h, 0,0,1,0,0,-4,19))
status = 2
check("Completed ray accepted", F.ray(h, 0,0,1,0,0,-4,19))
S.in_vehicle = true
F.selftest()
check("Defer ray test when driving", F.tries == 0)
S.in_vehicle, height = false, 6
F.selftest()
check("Defer ray test in the air", F.tries == 0)
height, M.paused = 1, true
F.selftest()
check("Defer ray test while paused", F.tries == 0)
M.paused = false
replies["ENTITY::GET_ENTITY_COORDS"] = function() return 0,0,1 end
vise.storage.set = function() error("full") end
F.selftest()
check("Storage failure does not abort the ray test", F.tries == 1 and F.wall_ok == true)
Sv.save("No room")
check("Failed preset write leaves no name", #Sv.names == 0)
vise.storage.set = storeValue
Sv.save(" A##B ")
check("Save label sanitization and persistence", data.save_names == "AB" and data["save:AB"] ~= nil)
local shown = false
for _,spec in M.specs[M.save_tab] do if spec.save_name == "AB" then shown = true end end
check("Fallback save menu refreshes", shown)
data.cfg, data.enabled = nil, false
cfg.enabled = true
vise.storage.set = function(k,v) if k=="cfg" then data.cfg = "partial" else storeValue(k,v) end end
save_settings()
check("Failed migration restores original stored value", data.enabled == false and data.cfg == nil)
vise.storage.set = storeValue
vise.input.just_pressed, vise.input.is_down = function() return true end, function() return true end
M.in_kb, S.test_requested = true, false
callbacks.tick(0.01)
check("Ignore hotkeys while typing", cfg.enabled and not S.test_requested)
note("Test HUD")
vise.ui.viewport_size = function() error("Unavailable") end
check("HUD tolerates unavailable viewport", pcall(callbacks.hud))
local drawn = false
vise.ui.viewport_size = function() return {width=1920,height=1080} end
vise.ui.measure_text = function() error("Unavailable") end
vise.ui.draw_rect = ignore
vise.ui.draw_text = function() drawn = true end
callbacks.hud()
check("HUD accepts table viewport and text fallback", drawn)
local canDamage, proofs, refuseProof, readable = false, 5, false, true
replies["ENTITY::GET_ENTITY_CAN_BE_DAMAGED"] = function() return canDamage end
replies["ENTITY::SET_ENTITY_CAN_BE_DAMAGED"] = function(_, v) canDamage = v end
replies["ENTITY::GET_ENTITY_PROOFS"] = function()
    if not readable then error("proofs unavailable") end
    return proofs
end
replies["ENTITY::SET_ENTITY_PROOFS"] = function(_, v)
    if not refuseProof then proofs = bit32.bor(v,0) end
end
local function protectedNPC()
    local ped = {handle=h,unprot=false,buffer=0,extra=0,wounds=0,limp=0,rag_until=0}
    S.tracked[h], S.count = ped, 1
    return ped
end
local protected = protectedNPC()
cfg.kill_anyone, cfg.kill_allies = true, true
readable = false
Rl.unprotect(protected, hp, true)
check("Unreadable snapshot leaves damage flags alone", not canDamage and proofs == 5 and not protected.unprot)
readable = true
Rl.unprotect(protected, hp, true)
check("Remove only readable damage protections", canDamage and proofs == 0 and protected.unprot)
check("No invincibility or relationship writes", not calls["ENTITY::SET_ENTITY_INVINCIBLE"]
    and not calls["ENTITY::SET_ENTITY_ONLY_DAMAGED_BY_RELATIONSHIP_GROUP"]
    and not calls["ENTITY::SET_ENTITY_CAN_BE_DAMAGED_BY_RELATIONSHIP_GROUP"])
proofs = 8
Rl.unprotect(protected, hp, true)
proofs = 16
Rl.restore(protected)
check("Restore saved proof bits alongside newer ones", not canDamage and proofs == 29 and not protected.unprot)
proofs = 0x80000001
Rl.unprotect(protected, hp, true)
Rl.restore(protected)
check("Signed native argument preserves high proof bit", proofs == 0x80000001)
proofs = 5
Rl.unprotect(protected, hp, true)
refuseProof = true
T.forget(protected, true)
check("Deferred cleanup keeps snapshot after rejected write", T.cleanup[h] and protected.unprot and not canDamage)
refuseProof = false
T.retry_cleanup(true)
check("Deferred cleanup verifies second write", proofs==5 and not T.cleanup[h] and not protected.unprot)
protected = protectedNPC()
Rl.unprotect(protected, hp, true)
local ally = Rl.ally
Rl.ally = function() return true end
cfg.kill_allies = false
Rl.unprotect(protected, hp, false)
check("Newly excluded ally regains protection", not canDamage and proofs==5)
Rl.ally = ally
cfg.kill_allies = true
Rl.unprotect(protected, hp, true)
vise.native.available = function() return true end
vise.input.just_pressed, vise.input.is_down = no, no
cfg.kill_anyone, M.was_kill_anyone = false, true
callbacks.tick(0.01)
check("Turning feature off restores protections", not canDamage and proofs == 5 and not protected.unprot)
cfg.kill_anyone, cfg.enabled, M.was_enabled = true, false, true
Rl.unprotect(protected, hp, true)
callbacks.tick(0.01)
check("Mod disable restores protection and releases NPC", not canDamage and proofs == 5 and S.count == 0)
protected = protectedNPC()
Rl.unprotect(protected, hp, true)
callbacks.unload()
check("Unload restores damage flag and proofs", calls["ENTITY::SET_ENTITY_CAN_BE_DAMAGED"][2] == false
    and calls["ENTITY::SET_ENTITY_PROOFS"][2]==5 and not protected.unprot)
check("Unload releases tracked NPC", S.tracked[h] == nil and S.count == 0)
replies["ENTITY::DOES_ENTITY_EXIST"] = no
local drunk, pain, mute = "AUDIO::SET_PED_IS_DRUNK", "AUDIO::PLAY_PAIN", "AUDIO::DISABLE_PED_PAIN_AUDIO"
calls[drunk], calls[pain], calls[mute] = nil, nil, nil
N.drunk(h,false,0)
N.pain(h,1)
W.silence(protected)
W.unsilence(protected)
check("Skip voice calls for a removed NPC", not calls[drunk] and not calls[pain] and not calls[mute])
print(passed, "offline checks passed")
