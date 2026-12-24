-- The whole mod running on one simulated person: staying down and staying hurt, long fights, holds,
-- a dripping face, bodies that lie still. Reported by players of 7.5.5; none of it may come back.
local function boot()
-- INSERT SCRIPT
    return {S=S,T=T,U=U,N=N,F=F,W=W,B=B,P=P,K=K,cfg=cfg,M=M,Pn=Pn,Sv=Sv,DEFAULTS=DEFAULTS,PRESETS=PRESETS,
        seed=function(n) rng_state = 0x2545F491+n*104729 for _ = 1, 20 do rand() end end}
end
local passed = 0
local function check(label, ok)
    assert(ok, label)
    passed += 1
    print("PASS", label)
end
local HZ = 45
local player = string.rep("p", 16)
local PISTOL, HANDS = 0x1B06D571, 0xA2719263
local HEAD, CHEST = 0x34C53E77, 0x8133DE19
local nr = 0

local function start(options, stored)
    data, callbacks, calls, replies = stored or {}, {}, {}, {}
    nr += 1
    local o = string.format("%016d", nr)
    local w = {o=o, t=100+nr*1000, x=1, y=1, z=1, walk=0, hp=200, mx=200, rag=0, vx=0, vy=0, vz=0, spin=0, logs={}, flags={},
        attr={}, drops={}, asks=0, lose=0, bone=HEAD, by=false, fights=false, weapon=HANDS, limits={}, hands=0, clips=0,
        keepsFlags=true, held=0}
    vise.native.available = function() return true end
    vise.storage.set = storeValue
    vise.storage.get = function(k) return data[k] end
    vise.log = function(s) table.insert(w.logs, s) end
    vise.anim = {
        request_dict=function() return true end, has_dict_loaded=function() return true end,
        play=function(_, _, clip) w.clip = clip w.clips += 1 return {status="playing"} end,
        is_playing=function(_, _, clip) return w.clip == clip end,
        stop=function() w.clip = nil end,
    }
    local function lying() return w.rag > w.t end
    local function pace() return math.min(w.walk, (w.limit or 3)*1.7) end -- the game's limit: 1 walk, 2 jog, 3 sprint
    replies["PLAYER::PLAYER_PED_ID"] = function() return player end
    replies["PLAYER::PLAYER_ID"] = function() return 1 end
    replies["MISC::GET_GAME_TIMER"] = function() return math.floor(w.t*1000) end
    replies["ENTITY::DOES_ENTITY_EXIST"] = function(h) return h == player or h == o end
    replies["PED::IS_PED_HUMAN"] = function(h) return h == o end
    replies["PED::IS_PED_A_PLAYER"] = function(h) return h == player end
    replies["ENTITY::IS_ENTITY_DEAD"] = function(h) return h == o and w.hp <= 0 end
    replies["PED::IS_PED_DEAD_OR_DYING"] = replies["ENTITY::IS_ENTITY_DEAD"]
    replies["ENTITY::GET_ENTITY_COORDS"] = function(h)
        if h == player then return 0, 0, 1 end
        return w.x, w.y, if lying() then w.z-0.8 else w.z
    end
    replies["ENTITY::GET_ENTITY_HEIGHT_ABOVE_GROUND"] = function(h) return if h == o then (if lying() then 0.2 else 1) + (w.up or 0) else 1 end
    replies["ENTITY::GET_ENTITY_HEALTH"] = function(h) return if h == player then 200 else w.hp end
    replies["ENTITY::GET_ENTITY_MAX_HEALTH"] = function(h) return if h == player then 200 else w.mx end
    replies["ENTITY::SET_ENTITY_HEALTH"] = function(h, v) if h == o then w.hp = v end end
    replies["ENTITY::SET_ENTITY_MAX_HEALTH"] = function(h, v) if h == o then w.mx = v end end
    replies["PED::SET_PED_MAX_HEALTH"] = replies["ENTITY::SET_ENTITY_MAX_HEALTH"]
    replies["ENTITY::GET_ENTITY_FORWARD_VECTOR"] = function(h) if h == player then return 0, 1, 0 end return 0, -1, 0 end
    replies["ENTITY::GET_ENTITY_SPEED"] = function(h) return if h ~= o then w.mySpeed or 0 elseif lying() then math.abs(w.vx) else pace() end
    replies["ENTITY::GET_ENTITY_VELOCITY"] = function(h) if h == o then return w.vx, w.vy, w.vz end return 0, 0, 0 end
    replies["ENTITY::SET_ENTITY_VELOCITY"] = function(h, x, y, z) if h == o then w.vx, w.vy, w.vz = x, y, z w.held += 1 end end
    replies["ENTITY::GET_ENTITY_ROTATION_VELOCITY"] = function() return 0, 0, w.spin end
    replies["ENTITY::SET_ENTITY_ANGULAR_VELOCITY"] = function(h, _, _, z) if h == o then w.spin = z end end
    replies["ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS"] = function(_, x, y, z) return w.x+x, w.y+y, w.z+z end
    replies["PED::GET_PED_BONE_COORDS"] = function(h, bone)
        if h == player then return 0, 0, 1 end
        bone = bit32.band(bone, 0xffffffff)
        local raised = bone == w.hand and (w.clip == "intro" or w.clip == "loop") -- the game's animation holds the head
        local up = if lying() then 0.2 elseif bone == HEAD or raised then 1.65 else 1
        return w.x + (if bone == w.elsewhere then 0.7 else 0), w.y, up
    end
    replies["CAMERA::GET_GAMEPLAY_CAM_COORD"] = function() return 0, -3, 1.7 end
    replies["CAMERA::GET_GAMEPLAY_CAM_ROT"] = function() return -5, 0, 0 end
    replies["PED::IS_PED_RAGDOLL"] = function(h) return h == o and lying() end
    replies["PED::_REQUEST_RAGDOLL_FOR_PED"] = function(h, req)
        if h ~= o then return true end
        w.asks += 1
        if w.lose > 0 then w.lose -= 1 return true end -- the game says yes and does nothing
        w.rag = math.max(w.rag, w.t + math.clamp(buffer.readi32(req, 4)/1000, 0.5, 6))
        return true
    end
    replies["PED::IS_PED_IN_MELEE_COMBAT"] = function() return w.weapon == HANDS end
    replies["PED::IS_PED_IN_COMBAT"] = function(h) return h == o and w.fights end
    replies["PED::IS_PED_PERFORMING_MELEE_ACTION"] = function() return true end
    replies["PED::GET_MELEE_TARGET_FOR_PED"] = function() return o end
    replies["PED::GET_CLOSEST_PED"] = function(_, _, _, _, _, _, buf) buffer.writestring(buf, 0, o) return true end
    replies["WEAPON::GET_SELECTED_PED_WEAPON"] = function(h) return if h == player then w.weapon else 0 end
    replies["WEAPON::GET_WEAPONTYPE_GROUP"] = function() return 0x18D5FA97 end
    replies["ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ENTITY"] = function(h, p) return h == o and p == player and w.by end
    replies["ENTITY::CLEAR_ENTITY_LAST_DAMAGE_ENTITY"] = function(h) if h == o then w.by = false end end
    replies["PED::GET_PED_LAST_DAMAGE_BONE"] = function(_, out) buffer.writeu32(out, 0, w.bone) return true end
    replies["PED::IS_PED_SHOOTING"] = function() return w.weapon == PISTOL and w.shot == true end
    replies["PED::RESURRECT_PED"] = function(h) if h == o then w.hp = 1 w.rag = 0 end end
    replies["PED::GET_PED_SOURCE_OF_DEATH"] = function() return player end
    replies["PED::_PED_WAS_KILLED_BY_HEADSHOT"] = function() return w.bone == HEAD end
    replies["PED::GET_PED_CONFIG_FLAG"] = function(_, id) return w.flags[id] == true end
    replies["PED::SET_PED_CONFIG_FLAG"] = function(_, id, on) if w.keepsFlags then w.flags[id] = on end end
    replies["PED::SET_PED_COMBAT_ATTRIBUTES"] = function(_, id, on) w.attr[id] = on end
    replies["TASK::TASK_COMBAT_PED"] = function() w.fights = true end
    replies["PED::WAS_PED_KNOCKED_OUT"] = function() return w.gameKo == true end
    replies["PED::_REMOVE_KNOCKED_OUT_STATE"] = function() w.gameKo = false w.freed = true end
    replies["PED::GET_PED_IS_GRAPPLING"] = function(h) return h == player and w.hold == true end
    replies["PED::GET_PED_IS_BEING_GRAPPLED"] = function(h) return h == o and w.hold == true end
    replies["PED::SET_PED_MAX_MOVE_BLEND_RATIO"] = function(_, v) w.limit = v end
    replies["GRAPHICS::_ADD_BLOOD_POOL_AT_COORDS_WITH_PARAMS"] = function(x, y) table.insert(w.drops, {w.t, x, y}) end
    replies["ENTITY::IS_ENTITY_ATTACHED"] = function() return w.carried == true end
    local a = boot()
    a.seed(nr) -- every try rolls its own dice
    w.hand = a.K.R_HAND
    a.cfg.enabled, a.cfg.log_hits, a.cfg.menu_pause, a.cfg.tough_on, a.cfg.blood_pools = true, true, false, false, false
    for k, v in options or {} do a.cfg[k] = v end
    function w.run(seconds, each)
        local stop = w.t+seconds
        while w.t < stop-1e-9 do
            w.t += 1/HZ
            if lying() then w.x += w.vx/HZ w.y += w.vy/HZ
            else w.x += pace()/HZ end
            callbacks.tick(1/HZ)
            if each then each() end
        end
    end
    function w.person() return a.S.tracked[o] end
    function w.down() return lying() end
    function w.said(text) return string.find(table.concat(w.logs, "\n"), text, 1, true) ~= nil end
    -- the game's side of a hit: a share of the health it sees, or a number
    function w.hit(bone, damage)
        w.bone, w.by, w.shot = bone, true, w.weapon == PISTOL
        w.hp = math.max(0, w.hp-damage)
        -- the game's own knockout (its yellow marker): a punch that takes them to a third of the maximum
        if w.line and w.weapon == HANDS and w.hp <= math.floor(w.mx/3) and w.flags[242] ~= true then
            w.gameKo, w.rag = true, math.max(w.rag, w.t+20)
            if w.line == "kills" then w.gameKo, w.hp = false, 0 end
        end
        w.run(1/HZ)
        w.shot = false
    end
    function w.third() w.hit(w.bone, w.hp-math.floor(w.mx/3)) end -- one of the game's critical hits
    w.run(1)
    assert(w.person(), "The mod watches them")
    return a, w
end
-- What the player asked for: they never just run off as if nothing happened.
local function fine(w)
    local t = w.person()
    return t ~= nil and t.state == "watch" and (t.sore or 0) == 0 and (w.limit or 3) > 2.5 and not w.down()
end

-- Down means down -------------------------------------------------------------------------------------
do
    local quick, up, headHeld, n, worst, far = 0, 0, 0, 40, 0, 0
    for _ = 1, n do
        -- a weak pistol headshot: the game kills outright, the mod brings them back
        local a, w = start({pi_head=0.1, head_instant=0, survive_chance=1})
        w.weapon = PISTOL
        w.run(0.6)
        w.lose = 2 -- the game forgets the first two ragdoll requests, as in the log
        w.hit(HEAD, w.hp)
        assert(w.hp > 0 and w.person(), "Brought back")
        local free, held, stood, x = false, false, 0, w.x
        w.walk = 5
        w.run(8, function() -- 7.5.5: on their feet for half of this time, and most of them ran
            local t = w.person()
            if t and (t.state == "downed" or t.state == "ko") and not w.down() then stood += 1/HZ end
        end)
        worst, far = math.max(worst, stood), math.max(far, w.x-x)
        w.run(17, function()
            free = free or fine(w)
            held = held or w.clip ~= nil
        end)
        if free then quick += 1 end
        if held then headHeld += 1 end
        local t = w.person()
        if t and t.state ~= "downed" and t.state ~= "dying" then up += 1 end
    end
    check(string.format("Nobody stands up again right after a headshot (%.1f s at most, 40 tries)", worst), worst < 0.8)
    check(string.format("Or runs (%.0f m at most in 8 seconds)", far), far < 20)
    check("Nobody walks off unhurt after a weak headshot (25 seconds each)", quick == 0)
    check(string.format("Most get a hand to the head with the game's animation (%d of 40)", headHeld), headHeld >= 20)
    check(string.format("And many are up again, hurt (%d of 40)", up), up >= 8)
end
do
    local a, w = start({head_instant=0})
    w.weapon = PISTOL
    w.run(0.6)
    local t = w.person()
    w.lose = 3
    a.W.start_downed(t, "crit")
    w.run(0.6)
    check("A lost request is asked again until they are down", w.down() and w.asks >= 4 and w.said("still standing, asked to go down again"))
    a, w = start()
    t = w.person()
    w.lose = 1e9
    a.W.start_downed(t, "crit")
    t.fatal = false
    w.run(10)
    check("Someone who can't fall isn't stuck: hurt, on their feet", t.state == "watch" and t.sore > 0 and w.said("can't be knocked down here")
        and not w.said("update failed"))
    a, w = start()
    t = w.person()
    w.lose = 1e9
    a.W.start_downed(t, "crit")
    t.fatal = true
    w.run(10)
    check("And someone who was to die, dies", w.hp <= 0 or w.person() == nil)
end
do
    local least, most, falls, ended = 1, 0, 0, 0
    for _ = 1, 12 do
        local a, w = start({hurt_s=30})
        replies["TASK::TASK_COMBAT_PED"] = nil -- this one walks away
        local t = w.person()
        a.W.recover(t, "test")
        a.W.sore(t, 2, true)
        w.walk = 5
        w.run(1)
        local n, up, x, asks = 0, 0, w.x, w.asks
        w.run(20, function() n += 1 if w.clip then up += 1 end end)
        least, most, falls = math.min(least, up/n), math.max(most, (w.x-x)/20), falls+w.asks-asks
        w.run(24)
        if t.sore == 0 and w.limit == 3 and w.clip == nil then ended += 1 end
    end
    check(string.format("Up again but hurt: a hand on the head nearly all the time (at least %d%%)", 100*least), least > 0.7)
    check(string.format("They walk, they don't run (%.1f m/s at most, 5 before)", most), most < 2.6)
    check(string.format("And stumble now and then (%d times in 12 walks of 20 seconds)", falls), falls >= 12 and falls <= 72)
    check("It wears off", ended == 12)
    local a, w = start({hurt_s=0})
    local t = w.person()
    a.W.sore(t, 2, true)
    w.run(1)
    check("Stay hurt at 0 is off", (t.sore or 0) == 0 and w.clip == nil)
end
do
    local a, w = start({guard_on=true})
    check("Next to them with bare hands the game's own rules stay on", w.flags[209] ~= true)
    w.weapon = PISTOL
    w.run(0.6)
    check("The game's critical hits are off once you have a gun", w.flags[209] == true and a.T.flag_ok.crit == true)
    w.weapon = HANDS
    w.run(0.6)
    check("Put it away and they're back", w.flags[209] == false)
    w.weapon = PISTOL
    w.run(0.6)
    w.bone = CHEST
    w.third()
    w.run(0.2)
    check("One that comes through is a hard hit, not a death", w.person() and a.T.crits == 1 and w.said("(game 132), health left 148")
        and w.hp > w.person().buffer and not w.said("killed outright"))
    a.T.forget(w.person(), true)
    check("Let go, they get the game's rules back", w.flags[209] == false)
    a, w = start({guard_on=false})
    check("Block criticals off leaves the switch alone", w.flags[209] == nil)
end

-- Fist fights --------------------------------------------------------------------------------------------
local function punch(w, bone, damage)
    w.hit(bone, damage)
    w.run(0.55)
end
do
    local counts, early, thrown = {}, 0, 0
    for _ = 1, 24 do
        local a, w = start({ko_fist_min=22, ko_fist_max=34})
        w.fights = true
        local n = 0
        while n < 90 do
            local t = w.person()
            if not t or t.state == "ko" or t.state == "dying" or t.gave_up then break end
            if w.down() then w.run(0.3) else
                n += 1
                if n % 10 == 5 then -- the game's own finishing blow
                    w.gameKo = true
                    punch(w, HEAD, math.floor(w.hp*2/3))
                else punch(w, if n % 3 == 0 then CHEST else HEAD, 18) end
            end
        end
        if n <= 6 then early += 1 end
        if w.gameKo and w.person() and w.person().state ~= "ko" then thrown += 1 end
        table.insert(counts, n)
    end
    table.sort(counts)
    check(string.format("A fight takes about 25 punches or more, takedowns included (middle: %d)", counts[12]), counts[12] >= 20)
    check(string.format("It rarely ends within six (%d of 24)", early), early <= 4)
    check("The game's own knockout is undone until they are nearly out", thrown == 0)
end
do
    local a, w = start()
    w.fights = true
    local t = w.person()
    punch(w, HEAD, 18)
    check("In a fair fight the game's one-punch knockouts are off", w.flags[242] and w.flags[272] and a.T.flag_ok.knockout)
    local hp = w.hp
    punch(w, HEAD, 90)
    check("One lucky punch takes a small bite", hp-w.hp <= a.F.punch_cap(t) and a.F.punch_cap(t) <= 12)
    check("They fight back and don't run", t.brave_on and w.attr[7] and w.attr[43])
    a.T.forget(t, true)
    check("All of that ends with the watching", w.flags[242] == false and w.flags[272] == false and w.attr[7] == false and w.attr[43] == false)
    a, w = start()
    w.keepsFlags, w.fights = false, true
    punch(w, HEAD, 18)
    punch(w, HEAD, 18)
    check("A game that doesn't keep the switches is noticed", a.T.flag_ok.knockout == false and w.said("the switch doesn't stay on here"))
end
do -- a hold: Ddsuave's report
    local a, w = start({ko_fist_min=20, ko_fist_max=20, ko_lucky=0})
    w.fights, w.hold = true, true
    w.run(0.3)
    local t, asks, n = w.person(), w.asks, 0
    while t.state == "watch" and n < 80 do
        n += 1
        punch(w, HEAD, 18)
        if t.state == "watch" then assert(w.asks == asks and not w.down(), "Pulled apart after "..n) end
    end
    check(string.format("Punches in a hold never throw them off you (%d of them)", n), n >= 8)
    check("The knockout ends it", t.state == "ko" and w.said("knocked out in a hold"))
    a, w = start()
    w.fights, w.hold = true, true
    w.run(0.3)
    check("Nothing of the mod can push someone you hold", a.N.ragdoll(w.o, a.K.RELAX, 500, 500) == false and not w.down())
    w.hold = false
    w.run(0.3)
    check("Let go of them and it can", a.N.ragdoll(w.o, a.K.RELAX, 500, 500) and w.down())
end

-- A beaten face drips -----------------------------------------------------------------------------------------
do
    local function beaten(punches, options)
        local a, w = start({drip_hits=6, drip_every=2, drip_for=40, drip_max=100, ko_on=false, daze_on=false, bleed_on=false, fight_on=true})
        for k, v in options or {} do a.cfg[k] = v end
        for _ = 1, punches do punch(w, HEAD, 6) end
        w.run(3)
        table.clear(w.drops)
        w.hit(HEAD, 6)
        local from = w.t
        table.clear(w.drops)
        w.walk = 1.4
        w.run(70)
        return a, w, from
    end
    local a, w, from = beaten(3)
    check("Too few punches: no drips", #w.drops == 0)
    a, w, from = beaten(8)
    local last, gaps = nil, {}
    for _, d in w.drops do
        if last then table.insert(gaps, d[1]-last[1]) end
        last = d
    end
    check(string.format("After that it drips by itself, without another punch (%d drops)", #w.drops), #w.drops >= 15 and #w.drops <= 24)
    table.sort(gaps)
    check(string.format("About every 2 seconds (middle: %.1f)", gaps[math.ceil(#gaps/2)]), math.abs(gaps[math.ceil(#gaps/2)]-2) < 0.4)
    check(string.format("As a trail behind them (%.0f m)", last[2]-w.drops[1][2]), last[2]-w.drops[1][2] > 30)
    check("And stops when its time is up", last[1]-from < 41.5)
    a, w = beaten(8, {drip_max=5})
    check("Never more than Drops each", #w.drops <= 5)
    a, w = beaten(8, {face_drips=false})
    check("Face drips off: nothing", #w.drops == 0)
end

-- Bodies lie still ------------------------------------------------------------------------------------------------
do
    local function dead(options)
        local a, w = start(options)
        w.weapon = PISTOL
        a.cfg.revive_on, a.cfg.trail_max = false, 0
        w.run(0.6)
        w.rag = 1e9
        w.hit(CHEST, w.hp)
        for _ = 1, 40 do -- dead, and past the first moment in which a new body is held anyway
            w.run(0.5)
            if w.hp <= 0 and w.person() == nil then break end
        end
        assert(w.hp <= 0, "Dead")
        w.run(3.5) -- the shot's own speed cap lasts 3 seconds
        return a, w
    end
    local a, w = dead()
    local x, y = w.x, w.y
    for _ = 1, 4 do
        w.vx, w.vy, w.spin = 4, 3, 14 -- something throws the body
        w.run(1.2)
    end
    local moved = math.sqrt((w.x-x)^2+(w.y-y)^2)
    check(string.format("A body that gets thrown and spun is held at once (%.1f m)", moved), moved < 4 and math.abs(w.vx) < 1.4 and math.abs(w.spin) < 3
        and w.said("held still"))
    a, w = dead()
    a.P.queue(w.o, 9, 9, 3, 12, 6, 1)
    a.B.laid(w.o, true, a.S.now)
    for _, p in a.S.pushes do assert(p.handle ~= w.o or (p.dvx or 0) == 0) end
    x = w.x
    w.run(2)
    check("A push still waiting for someone who died is dropped", math.abs(w.x-x) < 0.1)
    a, w = dead()
    w.vz, w.vx, w.up = -6, 3, 8
    local held = w.held
    w.run(1)
    check("A body falling from a roof falls", w.vz == -6 and w.held == held)
    a, w = dead()
    w.carried, w.vx = true, 2
    held = w.held
    w.run(1)
    check("One you carry comes along", w.held == held and w.vx == 2)
    a, w = dead({anti_launch=false})
    w.vx, w.spin = 4, 14
    held = w.held
    w.run(1)
    check("Anti-launch off leaves bodies to the game", w.held == held)
end

-- Headshots kill (7.5.6: "shooting their head a bunch doesn't kill them") ---------------------------------------------
local PUT = {
    {"standing", function() end},
    {"running off hurt", function(a, t) a.Pn.start_panic(t, {zone="chest", cls="gun", raw=20, bone=CHEST}) end},
    {"holding their head", function(a, t) a.W.start_head(t, HEAD, "shot") end},
    {"rocked", function(a, t) a.F.start_rocked(t, false) end},
    {"concussed", function(a, t) a.W.start_daze(t, "fist") end},
    {"knocked down in a fight", function(a, t, w) t.punches, t.last_punch, w.rag = 3, a.S.now, w.t+60 end},
    {"out cold", function(a, t) a.W.start_ko(t, "fist", "test") end},
    {"shot down", function(a, t) a.W.start_downed(t, "crit") end},
    {"shot in the leg", function(a, t) a.W.start_downed(t, "leg") end},
}
local function shoot(put, options, bone, damage, shots, gap)
    local a, w = start(options)
    w.weapon = PISTOL
    w.run(0.6)
    put(a, w.person(), w)
    w.run(0.8)
    local n = 0
    while n < shots and w.hp > 0 and w.person() do
        n += 1
        w.hit(bone, damage)
        w.run(gap)
    end
    w.run(1.5)
    return w.hp <= 0, n, a, w
end
do
    for _, p in PUT do
        local alive, worst = 0, 0
        for i = 1, 16 do
            local dead, n = shoot(p[2], {head_instant=0}, HEAD, if i%2 == 0 then 4 else 40, 3, 0.45)
            if not dead then alive += 1 end
            worst = math.max(worst, n)
        end
        check(string.format("Three headshots kill anyone, however little damage they do: %s (%d at most)", p[1], worst), alive == 0)
    end
    local lived, dead = 0, 0
    for _ = 1, 20 do
        if not shoot(PUT[1][2], {head_instant=0, pi_head=0.5}, HEAD, 40, 1, 0.5) then lived += 1 end
        if shoot(PUT[1][2], {head_max=1, head_instant=0}, HEAD, 4, 1, 0.5) then dead += 1 end
    end
    check(string.format("The first one still leaves them holding their head (%d of 20)", lived), lived == 20)
    check("Headshots to kill at 1: the first kills", dead == 20)
    lived = 0
    for _ = 1, 20 do if not shoot(PUT[1][2], {head_max=10, head_instant=0}, HEAD, 4, 2, 0.5) then lived += 1 end end
    check(string.format("At 10 some live through two (%d of 20)", lived), lived >= 4)
    lived, dead = 0, 0
    for _ = 1, 20 do if shoot(PUT[1][2], {head_instant=0}, HEAD, 40, 3, 0.1) then dead += 1 end end
    check("Shots right after each other count too", dead == 20)
    for _ = 1, 20 do if not shoot(PUT[1][2], {head_instant=0}, HEAD, 20, 3, 0) then lived += 1 end end
    check(string.format("One bullet that arrives in parts counts once (%d of 20 live)", lived), lived >= 18)
    local _, _, a = shoot(PUT[1][2], {}, HEAD, 40, 1, 0.5)
    check("The game's headshot damage is left alone", calls["PED::_SET_PED_HEADSHOT_DAMAGE_MULTIPLIER"] == nil and a.cfg.head_mult == nil)
end
do
    for _, p in {PUT[6], PUT[7], PUT[8]} do
        local alive, most = 0, 0
        for _ = 1, 12 do
            local dead, n = shoot(p[2], {downed_finish=0.1}, CHEST, 20, 14, 0.4)
            if not dead then alive += 1 end
            most = math.max(most, n)
        end
        check(string.format("Shots to the body end it as well: %s (%d at most)", p[1], most), alive == 0)
    end
    local ODD = 0xF7B787D4 -- a face bone the mod doesn't know, from a player's log
    local dead = 0
    for _ = 1, 12 do if shoot(PUT[8][2], {head_instant=0, downed_finish=0}, ODD, 20, 3, 0.45) then dead += 1 end end
    check("A headshot on someone lying down counts with an unknown bone too", dead == 12)
    local a, w = start({head_instant=0, downed_finish=0})
    w.weapon, w.elsewhere = PISTOL, ODD
    w.run(0.6)
    a.W.start_downed(w.person(), "crit")
    w.run(0.8)
    for _ = 1, 3 do w.hit(ODD, 20) w.run(0.45) end
    check("But not away from the head", w.person() and w.person().hs == 0)
end

-- The last punch is the game's own knockout, with its yellow marker ------------------------------------------------
local function knock(w, most)
    local n = 0
    while n < most do
        local t = w.person()
        if not t or t.state == "ko" or w.hp <= 0 then break end
        if w.down() then w.run(0.3) else n += 1 punch(w, if n%3 == 0 then CHEST else HEAD, 18) end
    end
    w.run(0.5)
    return n
end
do
    local marked, counts = 0, {}
    for _ = 1, 24 do
        local a, w = start({sucker_chance=0, give_up=0})
        w.fights, w.line = true, true
        table.insert(counts, knock(w, 90))
        local t = w.person()
        if t and t.state == "ko" and w.gameKo and t.low then marked += 1 end
    end
    table.sort(counts)
    check(string.format("A Standard fight takes about 18 punches (middle: %d)", counts[12]), counts[12] >= 13 and counts[12] <= 25)
    check(string.format("And ends with the game's own knockout (%d of 24)", marked), marked == 24)
end
local function ripe(options)
    local a, w = start(options)
    w.fights = true
    punch(w, HEAD, 18)
    local t = w.person()
    t.ko_frac, t.ko_slow = 0.99, false
    return a, w, t
end
do
    local a, w, t = ripe()
    local real = a.T.real(t)
    a.F.ripen(t, true)
    check("One punch before it, their health sits right above the game's line", t.low and w.hp == math.floor(w.mx/3)+4)
    check("What they really have left stays the same", a.T.real(t) == real and w.mx == t.owned_max)
    check("And the game may knock them out again", w.flags[242] ~= true)
    w.weapon = PISTOL
    w.run(0.4)
    check("Draw a gun and the hidden health is back at once", not t.low and a.T.real(t) == real and w.hp == t.owned_max-t.base_max-t.extra+real)
    a, w, t = ripe()
    a.F.ripen(t, true)
    w.run(5)
    check("Stop punching: it waits a while", t.low)
    w.run(4)
    check("Then it's back too", not t.low and w.hp > 100000)
    a, w, t = ripe()
    a.F.ripen(t, true)
    real = a.T.real(t)
    a.T.forget(t, true, "idle")
    check("Let go like that, they keep what they really had", w.mx == 200 and w.hp == real)
    a, w, t = ripe()
    w.line = true
    a.F.ripen(t, true)
    punch(w, CHEST, 18)
    check("The game's knockout is the mod's too", w.gameKo and t.state == "ko" and w.said("a knockout is the game's own now too"))
    t.end_t = a.S.now
    w.run(0.3)
    check("They come round from both", t.state ~= "ko" and w.freed and not w.gameKo and not t.low and w.hp > 100000)
end
do
    local a, w, t
    for i = 1, 5 do
        local first = a
        a, w, t = ripe()
        if first then a.T.line_ok, a.T.line_miss = first.T.line_ok, first.T.line_miss end
        a.F.ripen(t, true)
        if i < 5 then assert(t.low, "Tried") end
        punch(w, HEAD, 18)
        w.run(2.5)
        assert(t.state == "ko", "Knocked out by the mod alone")
    end
    check("Where the game has no such line, the mod knocks out alone and stops trying", a.T.line_ok == false and not t.low)
    a, w, t = ripe()
    w.line = "kills"
    a.F.ripen(t, true)
    punch(w, HEAD, 18)
    check("Where that punch kills, it's noticed the first time", w.hp == 0 and a.T.line_ok == false and w.said("a last punch kills here"))
    local first = a
    a, w, t = ripe()
    a.T.line_ok = first.T.line_ok
    w.line = "kills"
    a.F.ripen(t, true)
    punch(w, HEAD, 18)
    w.run(3)
    check("And nobody else dies of it", not t.low and w.hp > 100000 and t.state == "ko")
    a, w, t = ripe()
    a.F.ripen(t, true)
    replies["PED::GET_PED_SOURCE_OF_DEATH"] = function() return "9999999999999999" end
    w.hp = 0
    w.run(0.5)
    check("Unless someone else killed them", w.person() == nil and a.T.line_ok == nil)
    a, w, t = ripe()
    t.ko_frac = 0.85
    w.gameKo = true
    w.hit(HEAD, math.floor(w.hp*2/3))
    check("Nearly out, the game's knockout blow stands", t.state == "ko" and w.gameKo and a.T.real(t) > 0)
    a, w = start({ko_on=false})
    w.fights = true
    punch(w, HEAD, 18)
    w.gameKo = true
    w.hit(HEAD, math.floor(w.hp*2/3))
    check("With Knockouts off it's a knockout too, not a death", w.person().state == "ko" and w.hp > 0)
end

-- Holds end the way they do in the game --------------------------------------------------------------------------------
do
    local function choke(put, damage)
        local a, w = start()
        w.fights = true
        for _ = 1, 3 do punch(w, HEAD, 18) end
        local t = w.person()
        if put then put(a, t, w) w.run(0.3) end
        w.hold = true
        w.run(1.5)
        local allowed = w.flags[242] ~= true and w.flags[272] ~= true and w.flags[209] ~= true
        w.gameKo = true
        if damage then w.hit(HEAD, math.floor(w.hp*2/3)) end
        w.run(0.5)
        w.hold = false
        w.run(1)
        return allowed and t.state == "ko" and w.gameKo and w.hp > 0, w
    end
    local ok, w = choke(nil, true)
    check("Choke someone out in the middle of a fight and they're out", ok and w.said("knocked out in a hold"))
    check("Also when they were rocked", (choke(PUT[4][2], true)))
    check("Or concussed", (choke(PUT[5][2], true)))
    check("Or when the game takes no health for it", (choke(nil, false)))
end

-- "Better fist fights: Off" is the game's own fight ----------------------------------------------------------------------
do
    local a, w = start({fight_on=false})
    w.fights, w.line = true, true
    local t = w.person()
    check("Watched like everyone, with hidden health", w.hp == 100200 and w.mx == 100200)
    punch(w, HEAD, 18)
    check("The first punch takes it off", t.bare and w.mx == 200 and w.hp == 182 and t.buffer == 0)
    for _ = 1, 5 do punch(w, HEAD, 18) end
    check("Punches do what they do in the game, the mod only counts none", w.hp == 92 and t.ko_frac == 0 and t.state == "watch" and w.asks == 0)
    check("Blood stays", t.face_hits >= 5)
    w.weapon = PISTOL
    w.run(0.4)
    check("Draw a gun and it's back", not t.bare and w.mx == 100200 and w.hp == 100092)
    w.weapon = HANDS
    w.run(0.4)
    punch(w, HEAD, 18)
    punch(w, HEAD, 18)
    check("The game knocks them out at its own line", w.gameKo and w.hp == 56 and t.state == "watch" and a.S.stats.kos == 0)
    w.rag = w.t+20
    w.run(12)
    check("And they stay the game's while they're out", w.mx == 200 and t.bare and w.gameKo and not w.freed)
    w.gameKo, w.rag = false, 0
    w.run(1)
    check("Back up, they're watched as before", not t.bare and w.hp == 100056)
    a, w = start({fight_on=false})
    t = w.person()
    w.gameKo, w.rag = true, w.t+30
    w.hit(HEAD, math.floor(w.hp*2/3))
    check("One punch from the game is enough as well", t.bare and w.mx == 200 and w.hp == 66 and t.state == "watch" and w.gameKo)
    a, w = start({fight_on=false})
    t = w.person()
    replies["ENTITY::SET_ENTITY_MAX_HEALTH"] = function() end
    replies["PED::SET_PED_MAX_HEALTH"] = function() end
    for _ = 1, 3 do punch(w, HEAD, 18) end
    check("Someone whose maximum can't be changed stays with the mod", w.person() == t and not t.bare and w.mx == 100200 and w.hp > 100000)
end
do
    local a, w = start(nil, nil)
    a.T.forget(w.person(), true, "idle")
    w.gameKo, w.rag, w.hp = true, w.t+60, 66
    a.S.reject[w.o] = nil
    a.T.track(w.o, true)
    local t = w.person()
    check("Someone the game already knocked out gets no hidden health", t and t.bare and w.mx == 200 and w.hp == 66)
end

-- Old standards move along, choices stay ------------------------------------------------------------------------------
do
    local a = start()
    local function file(rev)
        local parts, n = {}, 0
        for k, v in a.DEFAULTS do
            n += 1
            if k == "hit_flinch_chance" then v = 0.6 elseif k == "sucker_chance" then v = 0.3 elseif k == "gun_damage" then v = 0.4 end
            table.insert(parts, k.."="..tostring(v))
        end
        if rev then table.insert(parts, "_r="..rev) n += 1 end
        return table.concat(parts, ";")..";_n="..n
    end
    local old = start(nil, {cfg_version=10, cfg=file(nil)})
    check("A 7.5.5 file gets the new standards for what was never touched", old.cfg.hit_flinch_chance == a.DEFAULTS.hit_flinch_chance
        and old.cfg.sucker_chance == a.DEFAULTS.sucker_chance)
    check("And keeps the player's own values", old.cfg.gun_damage == 0.4)
    local new = start(nil, {cfg_version=10, cfg=file(1)})
    check("Once: the same values chosen in 7.5.6 stay", new.cfg.hit_flinch_chance == 0.6 and new.cfg.sucker_chance == 0.3)
end
do -- 7.5.7: a Standard knockout takes 12 to 20 punches, it was 22 to 34 with every preset
    local a = start()
    local function file(rev, slump, lo, hi)
        local parts, n = {"head_mult=0.05", "head_mult_on=true"}, 2
        for k, v in a.DEFAULTS do
            if k ~= "head_max" then
                n += 1
                if k == "slump_s" then v = slump elseif k == "ko_fist_min" then v = lo elseif k == "ko_fist_max" then v = hi end
                table.insert(parts, k.."="..tostring(v))
            end
        end
        table.insert(parts, "_r="..rev)
        return table.concat(parts, ";")..";_n="..n+1
    end
    local function fists(...)
        local b = start(nil, {cfg_version=10, cfg=file(...)})
        return b.cfg.ko_fist_min.."-"..b.cfg.ko_fist_max, b
    end
    local got, b = fists(1, 40, 22, 34)
    check("Standard fights get shorter: "..got, got == "12-20" and b.cfg.head_max == 3 and not string.find(data.cfg, "head_mult", 1, true))
    check("Brutal ones stay long", (fists(1, 75, 22, 34)) == "22-34")
    check("Cinematic and Realistic get their own", (fists(1, 45, 22, 34)) == "16-26" and (fists(1, 20, 22, 34)) == "8-14")
    check("A player's own number stays", (fists(1, 40, 22, 60)) == "22-60" and (fists(1, 40, 30, 34)) == "30-34")
    check("And so does 22 to 34 chosen from now on", (fists(2, 40, 22, 34)) == "22-34")
    for i, p in a.PRESETS do
        a.M.load_preset(i)
        got = a.cfg.ko_fist_min.."-"..a.cfg.ko_fist_max
        check(p.name.." fights: "..got, got == ({"8-14", "16-26", "22-34"})[i])
    end
end
print(passed, "reaction checks passed")
