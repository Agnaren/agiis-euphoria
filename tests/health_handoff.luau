-- Run the packaged script against ordinary native responses. Changes to
-- ped.hp and ped.mx in the scenarios simulate a second health controller.
local function boot()
-- INSERT SCRIPT
    return {cfg=cfg, T=T, U=U, S=S, Scan=Scan, P=P, Lab=Lab, M=M, B=B}
end

local passed = 0
local function check(label, ok)
    assert(ok, label)
    passed += 1
    print("PASS", label)
end

local h, player = string.rep("a", 16), string.rep("p", 16)
local p_is -- (the numbers the game has for them)
local function start(options, body, how)
    data, callbacks, calls, replies = {}, {}, {}, {}
    vise.native.available = function() return true end
    vise.input.is_down, vise.input.just_pressed = no, no
    local a = boot()
    local p = {hp=if body then body[1] else 200, mx=if body then body[2] else 200, distance=1, exists=true, writes=0}
    for key, value in how or {} do p[key] = value end
    p_is = function(hp, mx) return p.hp==hp and p.mx==mx end
    a.cfg.tough_on = false
    a.cfg.fight_on = false
    a.cfg.guard_on = false
    for key, value in options or {} do a.cfg[key] = value end
    local s = a.S
    s.player, s.weapon_cls, s.now, s.shot_t = player, "fist", 10, -10
    s.in_vehicle, s.px, s.py, s.pz = false, 0, 0, 1
    replies["PLAYER::PLAYER_PED_ID"] = function() return player end
    replies["ENTITY::DOES_ENTITY_EXIST"] = function() return p.exists end
    replies["ENTITY::GET_ENTITY_COORDS"] = function(x) return if x==h then p.distance else 0, 0, 1 end
    replies["PED::IS_PED_HUMAN"] = function(x) return x==h end
    replies["PED::GET_MELEE_TARGET_FOR_PED"] = function() return h end
    replies["ENTITY::GET_ENTITY_MAX_HEALTH"] = function() return p.mx end
    replies["ENTITY::GET_ENTITY_HEALTH"] = function() return p.hp end
    replies["ENTITY::SET_ENTITY_HEALTH"] = function(_, val)
        p.writes += 1
        if p.interrupt then p.hp, p.mx = 185, 250
        elseif not p.refuseHP and not (p.saint and val <= 0) then p.hp = math.clamp(val, 0, p.mx) end
        if p.nudge and val > 1000 and not p.nudged then p.mx += p.nudge p.nudged = true end -- the game moves the maximum too
    end
    local function setMax(_, val)
        p.writes += 1
        if p.refuseMax then return end
        p.mx = if p.short and val >= p.short then val - 1 else val -- the game rounds
        if p.other and val < 1000 then p.mx = p.other end
        if p.clamp then p.hp = math.min(p.hp, p.mx) end
    end
    replies["ENTITY::SET_ENTITY_MAX_HEALTH"] = setMax
    replies["PED::SET_PED_MAX_HEALTH"] = setMax
    replies["ENTITY::GET_ENTITY_HEIGHT_ABOVE_GROUND"] = function() return 1 end
    a.Scan.melee()
    assert(s.tracked[h], "fixture NPC not tracked")
    p.writes = 0
    table.clear(calls)
    return a, p, s.tracked[h]
end

local function toggle()
    vise.input.is_down = function(k) return k=="CTRL" or k=="SHIFT" end
    vise.input.just_pressed = function(k) return k=="R" end
    callbacks.tick(0.1)
    vise.input.is_down, vise.input.just_pressed = no, no
end

local function runTicks(n)
    for i = 1,n do callbacks.tick(0.1) end
end

local function noReaction(a)
    return not a.S.tracked[h] and a.S.count==0 and a.S.stats.kos==0 and a.S.stats.kills==0
        and not calls["TASK::CLEAR_PED_TASKS"] and not calls["PED::_REQUEST_RAGDOLL_FOR_PED"]
        and not calls["PED::RESURRECT_PED"] and not calls["ENTITY::CLEAR_ENTITY_LAST_DAMAGE_ENTITY"]
end

-- 7.7.0: someone whose health another script (or the game) sets is watched on from the start, with exactly that health
local function watchedOn(a, t, hp, mx)
    local n = a.S.tracked[h]
    return n ~= nil and n ~= t and n.state=="watch" and n.wounds==0 and n.buffer==0 and n.extra==0 and n.base_max==mx
        and n.owned_max==mx and n.last_hp==hp and p_is(hp,mx) and a.S.count==1 and a.S.stats.kos==0 and a.S.stats.kills==0
        and not calls["TASK::CLEAR_PED_TASKS"] and not calls["PED::_REQUEST_RAGDOLL_FOR_PED"] and not calls["PED::RESURRECT_PED"]
end

for _, ko in {true, false} do
    local a,p,t = start({ko_on=ko})
    assert(p.hp==100200 and p.mx==100200)
    a.S.melee_t = a.S.now-0.1
    p.hp, p.mx = 200, 200
    a.U.ped(t)
    check(if ko then "Melee health reset does not cause a false KO" else "Reset with KO off does not trigger death",
        watchedOn(a,t,200,200) and p.writes==0)
end

do
    local a,p,t = start()
    p.hp, p.mx = 250, 250
    a.T.forget(t, true)
    check("Late cleanup preserves 250/250 instead of writing 1/200", p.hp==250 and p.mx==250 and p.writes==0)
    a.T.track(h)
    a.Scan.melee()
    replies["PED::GET_CLOSEST_PED"] = function(_,_,_,_,_,_,buf)
        buffer.writestring(buf,0,h)
        return true
    end
    a.Scan.near()
    check("Neither melee nor proximity reacquires a released foreign NPC in the same moment", noReaction(a) and p.writes==0)
    p.distance=150
    replies["PED::GET_MELEE_TARGET_FOR_PED"], replies["PED::GET_CLOSEST_PED"] = no, no
    runTicks(15)
    check("Distance does not expire a confirmed conflict", p.writes==0 and a.T.holds[h].external)
    runTicks(20)
    check("Settled health ends the hold after a few seconds", not a.T.holds[h] and a.T.tries[h]==1 and p.writes==0)
    a.T.hold(h, true)
    p.hp, p.mx = 100, 900
    for i=1,140 do
        p.hp = 100 + i
        callbacks.tick(0.1)
    end
    check("Health that is still going up isn't settled", a.T.holds[h] and p.writes==0)
    for i=1,100 do
        p.hp = 240 + 5*i
        a.S.real += 5
        a.T.sweep_holds()
    end
    check("However long that takes", a.T.holds[h] and p.writes==0)
    p.hp, p.mx = 5000, 5000
    for i=1,20 do
        a.S.real += 5
        a.T.sweep_holds()
    end
    check("Nor is a boss with thousands of health", a.T.holds[h] and p.writes==0)
    p.hp, p.mx = 250, 250
    a.T.tries[h] = 6
    a.T.holds[h].at = a.S.real
    a.S.real += 7.5
    a.T.sweep_holds()
    check("After many times it takes eight seconds", a.T.holds[h] and a.T.holds[h].hp~=250 and p.writes==0)
    for i=1,2 do
        a.S.real += 5
        a.T.sweep_holds()
    end
    check("But nobody is given up for good", not a.T.holds[h] and a.T.tries[h]==7 and p.writes==0)
    a.S.reject[h] = nil
    a.T.track(h)
    check("They are watched again, without hidden health", a.S.tracked[h]~=nil and a.S.tracked[h].buffer==0
        and p.hp==250 and p.mx==250 and p.writes==0)
    a.T.hold(h, true)
    a.T.forget(a.S.tracked[h], true, "idle")
    a.T.tries[h] = nil
    p.exists=false
    a.S.real+=3
    a.T.sweep_holds()
    check("A confirmed despawn frees the handle", not a.T.holds[h])
    p.exists,p.hp,p.mx = true,200,200
    a.S.reject[h] = nil
    a.T.track(h)
    local nextPed=a.S.tracked[h]
    local writes=p.writes
    a.T.forget(t,true)
    check("An old record cannot release a replacement NPC", nextPed and nextPed~=t and a.S.tracked[h]==nextPed and p.writes==writes)
end

do
    local a,p,t = start()
    a.S.melee_t = a.S.now
    p.hp=175
    a.U.ped(t)
    check("HP-only reset removes the owned maximum without changing HP", watchedOn(a,t,175,200)
        and not calls["ENTITY::SET_ENTITY_HEALTH"])
    a,p,t = start()
    p.hp=250
    a.U.ped(t)
    check("HP-only reset above the old base is not clamped, only our maximum comes off", watchedOn(a,t,250,200)
        and not calls["ENTITY::SET_ENTITY_HEALTH"])
    a,p,t = start({death_buffer=0})
    p.mx=350
    a.U.ped(t)
    check("Without hidden health a new maximum is just that", a.S.tracked[h]==t and t.base_max==350 and t.owned_max==350
        and t.last_hp==200 and t.state=="watch" and p.mx==350 and p.hp==200 and p.writes==0)
    p.hp,p.mx=90,150
    a.U.ped(t)
    check("Health that came with it isn't a hit", a.S.tracked[h]==t and t.last_hp==90 and t.wounds==0 and p.writes==0)
    a,p,t = start()
    p.hp,p.mx=100150,250
    a.U.ped(t)
    check("A new maximum alone doesn't leave our hidden health on them", watchedOn(a,t,150,250))
    a,p,t = start()
    p.hp,p.mx=100200,150
    a.U.ped(t)
    check("Nor more health than the new maximum", watchedOn(a,t,150,150))
    a,p,t=start({tough_on=true,tough_chance=1,tough_min=1.5,tough_max=1.5})
    assert(p.mx==100300 and p.hp==100300)
    p.hp,p.mx=120,240
    a.U.ped(t)
    check("Toughness and hidden health leave a replacement maximum intact", watchedOn(a,t,120,240) and p.writes==0)
    a,p,t=start()
    p.hp,p.mx=0,220
    a.S.shot_t=a.S.now
    a.U.ped(t)
    check("A changed maximum prevents a false resurrection", noReaction(a) and p.writes==0)
end

do
    local a,p,t=start()
    p.hp=100137
    p.clamp=true
    a.T.forget(t,true)
    check("Real damage survives a game that clamps HP during max restoration", p.hp==137 and p.mx==200)
    a,p,t=start({death_buffer=0})
    t.buffer=1 -- the menu can simulate a buffer during reaction tests
    a.T.forget(t,true)
    check("A simulated buffer is never subtracted on release", p.hp==200 and p.writes==0)
    a,p,t=start()
    a.S.melee_t=a.S.now-0.1
    p.hp-=15000
    a.U.ped(t)
    check("A real takedown with the intact maximum still triggers a KO",a.S.tracked[h]==t and t.state=="ko" and a.S.stats.kos==1)
    table.clear(calls)
    p.hp,p.mx=155,180
    a.U.ped(t)
    check("A changed maximum during a KO releases control without taking a new task",
        a.S.tracked[h]~=t and a.S.tracked[h].state=="watch" and calls["PED::SET_PED_KEEP_TASK"][2]==false
        and not calls["TASK::CLEAR_PED_TASKS"] and not calls["ENTITY::SET_ENTITY_HEALTH"] and p.hp==155)
    a,p,t=start({death_buffer=1000})
    p.hp=975
    check("A normal hit through a smaller buffer remains eligible for reactions",a.T.check_health(t,p.hp) and a.S.tracked[h]==t)
    a.T.forget(t,true)
    check("Switching off before a reaction never forces one HP",p.mx==200 and p.hp>1 and p.hp<=200)
    a,p,t=start({death_buffer=1000})
    p.hp=200
    a.U.ped(t)
    check("Small buffer still detects a reset to normal HP",watchedOn(a,t,200,200))
    a,p,t=start()
    p.hp,p.mx=250,250
    replies["ENTITY::GET_ENTITY_MAX_HEALTH"]=function() error("not readable") end
    a.U.ped(t)
    check("An unreadable maximum defers hit processing", a.S.tracked[h]==t and p.writes==0 and t.last_hp==100200)
    a.T.forget(t,true)
    check("No cached HP subtraction on unreadable cleanup",p.hp==250 and p.mx==250 and p.writes==0)
end

do
    local a,p,t=start()
    a.P.queue(h,2,1,2,5,2,1)
    a.P.sn_c, a.Scan.sn_h, a.Scan.far_h = h,h,h
    table.insert(a.S.reflexes, {h=h,t=t})
    table.insert(a.Lab.later, {t=t,at=25,n=1})
    p.hp,p.mx=221,221
    a.U.ped(t)
    check("Handoff discards queued forces, reflexes, sniper hooks and delayed tests",
        #a.S.pushes==0 and #a.S.reflexes==0 and #a.Lab.later==0 and not a.P.sn_c and not a.Scan.sn_h and not a.Scan.far_h)
    a,p,t=start()
    p.hp,p.mx=250,250
    a.T.apply_buffer(t)
    check("Pending buffer retry cannot replace outside health",a.S.tracked[h]==t and p.hp==250 and p.mx==250 and p.writes==0)
    a.U.ped(t)
    check("And the next look takes that over",watchedOn(a,t,250,250) and p.writes==0)
    a,p,t=start({death_buffer=0})
    t.buf_want=100000
    p.interrupt=true
    a.T.apply_buffer(t)
    check("An interrupted buffer write cannot run a fallback over new values",watchedOn(a,t,185,250))
    a,p,t=start()
    replies["ENTITY::SET_ENTITY_MAX_HEALTH"]=function() p.hp,p.mx=220,270 end
    a.T.forget(t,true)
    check("A maximum change between setters stops the second setter",p.hp==220 and p.mx==270
        and not calls["PED::SET_PED_MAX_HEALTH"] and not calls["ENTITY::SET_ENTITY_HEALTH"] and a.T.holds[h].external)
    a,p,t=start({death_buffer=0})
    t.buf_want=100000
    p.refuseHP=true
    a.T.apply_buffer(t)
    check("A refused HP addition returns the unclaimed maximum",p.mx==200 and p.hp==200 and t.buffer==0 and t.buf_retry_t>0)
end

do
    local a,p,t=start()
    toggle()
    check("Ctrl+Shift+R releases and saves the off setting",not a.cfg.enabled and a.S.count==0
        and p.hp==200 and p.mx==200 and string.find(data.cfg,"enabled=false",1,true))
    p.writes,p.hp,p.mx=0,250,250
    table.clear(calls)
    a.T.track(h)
    runTicks(100)
    check("Disabled for ten seconds without scanning or writing",not a.S.tracked[h] and p.writes==0
        and not calls["PED::GET_MELEE_TARGET_FOR_PED"])
    a.M.open=true
    a.M.update_pause()
    check("Opening the menu while disabled does not alter game time",not calls["MISC::SET_TIME_SCALE"])
    a.M.open=false
    replies["PED::GET_MELEE_TARGET_FOR_PED"]=no
    toggle()
    runTicks(15)
    check("Rapid re-enable keeps released nearby NPCs out", a.cfg.enabled and not a.S.tracked[h] and p.writes==0)
    p.distance=75
    runTicks(45)
    check("A new maximum while it was off: they take a few seconds longer",not a.T.holds[h] and p.writes==0)
    a,p,t=start()
    toggle()
    toggle()
    runTicks(10)
    check("Off and on again: left alone for a moment",a.T.holds[h] and not a.S.tracked[h])
    runTicks(40)
    check("Then the people next to you are watched again",a.S.tracked[h] and not a.T.holds[h] and p.hp==100200)
    a,p,t=start()
    toggle()
    runTicks(100)
    toggle()
    runTicks(15)
    check("Off for longer: as soon as it's back on",a.S.tracked[h] and p.hp==100200)
    a,p,t=start()
    p.hp,p.mx=250,250
    replies["PED::GET_MELEE_TARGET_FOR_PED"]=no
    toggle()
    toggle()
    runTicks(20)
    check("Late off/on cycle cannot corrupt health or reapply the buffer",p.hp==250 and p.mx==250 and p.writes==0 and not a.S.tracked[h])
    callbacks.unload()
    check("Unload leaves the released NPC alone",p.writes==0)
    a,p,t=start()
    p.hp,p.mx=250,250
    callbacks.unload()
    check("Unloading directly also preserves a replacement health system",p.hp==250 and p.mx==250 and p.writes==0)
end

do
    local a,p,t=start()
    p.refuseMax=true
    a.T.forget(t,true)
    assert(a.T.cleanup[h])
    p.refuseMax,p.writes,p.hp,p.mx=false,0,250,250
    a.T.retry_cleanup(true)
    check("Discard delayed cleanup when max health changes",p.mx==250 and p.hp==250 and p.writes==0 and not a.T.cleanup[h])
    a,p,t=start()
    p.refuseMax=true
    a.T.forget(t,true)
    p.refuseMax,p.writes,p.hp=false,0,155
    a.T.retry_cleanup(true)
    check("Discard delayed cleanup when only current HP changes",p.hp==155 and p.writes==0 and not a.T.cleanup[h])
    a,p,t=start()
    p.refuseMax=true
    a.T.forget(t,true)
    p.refuseMax=false
    a.T.retry_cleanup(true)
    check("Unchanged snapshots allow a verified retry while active",p.hp==200 and p.mx==200 and not a.T.cleanup[h])
    a,p,t=start()
    p.refuseMax=true
    a.T.forget(t,true)
    for i=1,4 do a.T.retry_cleanup(true) end
    p.writes=0
    a.T.retry_cleanup(true)
    check("Permanent refusal cannot cause an infinite write loop",not a.T.cleanup[h] and a.T.holds[h] and p.writes==0)
    a,p,t=start()
    p.refuseMax=true
    toggle()
    p.refuseMax,p.writes,p.hp,p.mx=false,0,250,250
    runTicks(30)
    toggle()
    runTicks(30)
    runTicks(30)
    check("A rejected reset at switch-off never resumes after re-enable",not a.T.cleanup[h] and a.S.tracked[h].base_max==250)
    a.T.forget(a.S.tracked[h],true,"idle")
    check("Watched again they keep their new maximum",p.hp==250 and p.mx==250)
    a,p,t=start()
    p.refuseMax=true
    a.T.forget(t,true)
    assert(a.T.cleanup[h])
    p.refuseMax,p.writes=false,0
    toggle()
    runTicks(30)
    callbacks.unload()
    check("Disable cancels already queued writes, including unload",p.writes==0 and not a.T.cleanup[h])
end

-- Hidden health that stayed on someone (7.6): with it nobody could ever kill them
do
    for _,k in {{100180,100200,180,200},{100200,100200,200,200},{250150,250150,150,150},{30120,30200,120,200},{35,100200,35,200},
        {100900,101000,900,1000}} do
        local a,p,t = start(nil,{k[1],k[2]})
        assert(t.base_max==k[4] and p.mx==t.buffer+k[4] and p.hp-t.buffer==k[3], k[1].." of "..k[2])
        a.T.forget(t,true,"idle")
        check(string.format("%d of %d was a leftover of ours: %d of %d again",k[1],k[2],k[3],k[4]),p.hp==k[3] and p.mx==k[4])
    end
    for _,k in {{5000,5000},{100000,100000},{1000000,1000000},{45000,50000},{102500,102500}} do
        local a,p,t = start(nil,{k[1],k[2]})
        a.T.forget(t,true,"idle")
        check(string.format("%d of %d is another mod's, and stays",k[1],k[2]),p.hp==k[1] and p.mx==k[2] and t.buffer==0)
    end
end
do
    for _,k in {{200,200,200},{150,150,150},{1000000,1000000,200},{100040,100040,200},{102500,102500,200}} do
        local a,p,t = start()
        p.mx = k[1]
        a.U.ped(t)
        check(string.format("Another mod sets their maximum to %d: ours comes off (%d of %d)",k[1],k[3],k[2]),
            watchedOn(a,t,k[3],k[2]))
    end
    for _,k in {{100300,300},{100150,150},{101000,1000},{100050,50}} do
        local a,p,t = start()
        p.mx = k[1]
        a.U.ped(t)
        check(string.format("A maximum of %d is theirs plus ours: theirs is %d now, and nothing else changes",k[1],k[2]),a.S.tracked[h]==t
            and t.base_max==k[2] and t.owned_max==k[1] and t.buffer==100000 and t.last_hp==100200 and t.wounds==0 and p.writes==0)
        a.T.forget(t,true,"idle")
        check(string.format("Let go, all of ours comes off (%d of %d)",math.min(200,k[2]),k[2]),p.mx==k[2] and p.hp==math.min(200,k[2]))
    end
    local a,p,t = start()
    p.mx,p.hp = 5000,5000
    a.U.ped(t)
    check("Both changed: theirs from now on",watchedOn(a,t,5000,5000))
    a,p,t = start()
    p.mx,p.hp = 90000,90000
    a.U.ped(t)
    check("Also when theirs is nearly as high as ours",watchedOn(a,t,90000,90000))
    a,p,t = start()
    p.hp = t.buffer-20 -- on the ground, and nothing of their own left
    t.last_hp,p.mx = p.hp,100300
    a.U.ped(t)
    check("Nothing of their own left, and a new maximum: they stay as badly off",a.S.tracked[h]==t and t.base_max==300 and a.T.real(t)==-20)
    a.T.forget(t,true,"idle")
    check("Let go, ours comes off too",p.mx==300 and p.hp>=1 and p.hp<=300)
end
-- 7.6.4: the game's own critical hit cuts everything to a third. That isn't someone else changing their health, however little is hidden.
do
    for _,b in {1000,30000,100000} do
        for _,off in {0,-1,1} do
            local a,p,t = start({death_buffer=b})
            assert(t.buffer==b and p.mx==200+b, tostring(p.mx))
            local third=math.floor(p.mx/3)+off
            check(string.format("%d hidden: a third (%d of %d) is a hit, not a new health",b,third,p.mx),not a.T.health_changed(t,third,p.mx))
            if b==1000 then
                check("But half of that is",a.T.health_changed(t,math.floor(third/2),p.mx) and a.T.health_changed(t,200,p.mx))
            end
        end
    end
end
-- 7.6.4: the game rounds, and holds a maximum one lower than what it was told
do
    for _,k in {{1000,"only the big number"},{1,"every number"}} do
        local a,p,t = start(nil,nil,{short=k[1]})
        assert(t.buffer==100000 and p.mx==100199 and t.owned_max==100199 and p.hp-t.buffer>=199, tostring(p.mx))
        for i=1,20 do a.S.now+=0.1 a.U.ped(t) end
        check("Rounded, "..k[2]..": it stays on, and nobody takes it for another mod",a.S.tracked[h]==t and t.buffer==100000
            and not a.T.holds[h] and a.T.odd==0)
        a.T.forget(t,true,"idle")
        check("Rounded, "..k[2]..": all of it comes off again",p.hp>=198 and p.hp<=200 and p.mx>=199 and p.mx<=200
            and not a.T.holds[h] and a.T.odd==0)
        a.S.reject[h]=nil
        a.T.track(h)
        t=a.S.tracked[h]
        check("Rounded, "..k[2]..": and on again as often as it takes",t and t.buffer==100000 and (a.T.tries[h] or 0)==0)
    end
    local a,p,t = start(nil,{279,279},{short=1})
    for i=1,30 do
        a.T.forget(a.S.tracked[h],true,"idle")
        a.S.reject[h]=nil
        a.T.track(h)
    end
    a.T.forget(a.S.tracked[h],true,"idle")
    check("Thirty times on and off costs next to nothing",p.hp>=240 and p.hp<=279 and p.mx<=279)
end
-- 7.6.4: whatever gets in between, nobody is left with hidden health
do
    for _,k in {{other=120},{other=199},{other=650}} do
        local a,p,t = start(nil,nil,k)
        a.T.forget(t,true,"idle")
        check(string.format("Their maximum turns out as %d: their health is ordinary",k.other),p.hp>=1 and p.hp<=200 and p.mx==k.other)
    end
    local a,p,t = start()
    p.refuseMax,p.refuseHP = true,true
    a.T.forget(t,true,"idle")
    a.T.hold(h,true)
    assert(p.hp==100200 and p.mx==100200 and not a.S.tracked[h])
    p.refuseMax,p.refuseHP = false,false
    replies["PED::GET_MELEE_TARGET_FOR_PED"] = no
    a.S.real += 40
    a.T.sweep_holds()
    check("Refused at first, it comes off someone on hold",p.hp==200 and p.mx==200)
    a,p,t = start()
    a.T.hold(h,true)
    a.S.tracked[h],a.S.count = nil,0
    p.mx = 150
    a.S.real += 40
    a.T.sweep_holds()
    check("Someone on hold with more health than any maximum allows",p.hp==150 and p.mx==150)
    a,p,t = start()
    a.T.hold(h,true)
    a.S.tracked[h],a.S.count = nil,0
    p.mx,p.hp = 5000,5000
    a.S.real += 40
    a.T.sweep_holds()
    check("But not another mod's numbers",p.hp==5000 and p.mx==5000)
    a,p,t = start()
    t.low,t.buffer,t.last_hp,p.hp = true,33300,33400,33400 -- where the game makes a knockout
    p.mx = 150
    a.U.ped(t)
    check("At the game's knockout line it's the same",watchedOn(a,t,100,150))
    a,p,t = start({death_buffer=1000})
    p.mx = 180
    a.U.ped(t)
    check("Also with the smallest hidden health",watchedOn(a,t,180,180))
end
-- 7.6.4: someone the game doesn't let die
do
    local function die(how)
        local a,p,t = start({log_hits=true})
        for key,value in how do p[key]=value end
        replies["PED::IS_PED_DEAD_OR_DYING"] = function(x) return x==h and p.hp<=0 end
        t.let_go = true
        a.B.add_corpse(t)
        a.T.forget(t,false)
        return a,p
    end
    local function wait(a,s)
        for i=1,math.floor(s*10) do
            a.S.now += 0.1
            a.B.update_corpses()
        end
    end
    local a,p = die({hp=0})
    wait(a,30)
    check("The dead stay dead to the mod",a.S.corpse_set[h] and #a.S.corpses==1)
    a,p = die({})
    wait(a,1)
    check("Still alive: once more, and it works",p.hp==0 and a.S.corpse_set[h])
    a,p = die({saint=true})
    wait(a,3)
    check("The game says no: an ordinary person again, without hidden health",p.hp==200 and p.mx==200 and not a.S.corpse_set[h]
        and #a.S.corpses==0)
    a.S.reject[h]=nil
    a.T.track(h)
    check("And the mod looks after them again",a.S.tracked[h] and a.S.tracked[h].buffer==100000)
    a,p = die({hp=0})
    wait(a,20)
    p.hp = 120
    wait(a,3)
    check("Someone brought back to life later isn't killed again",p.hp==120 and p.mx==200 and not a.S.corpse_set[h])
end
-- 7.7.0: the game often moves the maximum of tough people by one right after their health is set ("100270 of 100270, it
-- was 270 of 270" in the logs). They were let go of then, for seconds.
for _, health in {100, 180, 200, 279} do
    for _, how in {{nudge=1}, {nudge=-1}, {nudge=1,short=1}, {nudge=-1,short=1000}} do
        local label = string.format("(%d, moved by %d%s)",health,how.nudge,if how.short then ", rounded" else "")
        local a,p,t = start({tough_on=true,tough_chance=1,tough_min=1.5,tough_max=1.5},{health,health},how)
        for i=1,60 do
            a.S.now += 0.1
            if a.S.tracked[h] then a.U.ped(a.S.tracked[h]) end
        end
        local n = a.S.tracked[h]
        check("Tough people stay watched when the game moves their maximum "..label,n==t and n.buffer==100000 and n.extra>0
            and not a.T.holds[h] and (a.T.tries[h] or 0)==0)
        a.T.forget(n,true)
        check("And they get their own health back "..label,math.abs(p.hp-health)<=2 and math.abs(p.mx-health)<=2)
    end
end
do
    local a,p,t = start()
    a.S.player = h
    callbacks.tick(0.1)
    replies["PLAYER::PLAYER_PED_ID"] = function() return h end
    runTicks(5)
    check("Switch to someone the mod watched and you have your own health",not a.S.tracked[h] and p.mx==200 and p.hp==200)
end
print(passed,"handoff checks passed")
