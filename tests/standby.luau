-- VISE stops an update for good after a limit or an error. Then nobody may keep the hidden health, the menu key
-- has to work again, and the game may not stay frozen.
local function boot()
-- INSERT SCRIPT
    return {S=S,T=T,M=M,C=C,cfg=cfg}
end

local passed=0
local function check(message,ok)
    assert(ok,message)
    passed+=1
    print("PASS",message)
end
local player,h=string.rep("p",16),string.rep("a",16)
local F1=0x70

local function start()
    data,callbacks,calls,replies={},{},{},{}
    callbacks.trouble=true
    local p={hp=200,mx=200,logs={},keys={},scale=1,stopped={},drawn={},opens=0,freed=0,updates=0}
    vise.log=function(s) table.insert(p.logs,s) end
    vise.native.available=function() return true end
    vise.input.is_down,vise.input.just_pressed=no,no
    vise.input.is_key_down=function(vk) return p.keys[vk]==true end
    vise.ui.viewport_size=function() return 1920,1080 end
    vise.ui.draw_text=function(_,_,s) table.insert(p.drawn,s) end
    vise.ui.draw_rect=ignore
    replies["PLAYER::PLAYER_PED_ID"]=function() return player end
    replies["ENTITY::DOES_ENTITY_EXIST"]=function() return true end
    replies["ENTITY::GET_ENTITY_COORDS"]=function(k) return if k==h then 2 else 0,0,1 end
    replies["ENTITY::GET_ENTITY_HEIGHT_ABOVE_GROUND"]=function() return 1 end
    replies["PED::IS_PED_HUMAN"]=function(k) return k==h end
    replies["ENTITY::GET_ENTITY_HEALTH"]=function(k) return if k==h then p.hp else 200 end
    replies["ENTITY::GET_ENTITY_MAX_HEALTH"]=function(k) return if k==h then p.mx else 200 end
    replies["ENTITY::SET_ENTITY_HEALTH"]=function(k,n) if k==h then p.hp=n end end
    replies["ENTITY::SET_ENTITY_MAX_HEALTH"]=function(k,n)
        if k==h then
            if p.mx>1000 and n<=1000 then p.freed+=1 end
            p.mx=n
        end
    end
    replies["PED::SET_PED_MAX_HEALTH"]=replies["ENTITY::SET_ENTITY_MAX_HEALTH"]
    replies["PED::GET_CLOSEST_PED"]=function(_,_,_,_,_,_,buf) buffer.writestring(buf,0,h) return true end
    replies["MISC::SET_TIME_SCALE"]=function(n) p.scale=n end
    local a=boot()
    a.cfg.tough_on,a.cfg.guard_on=false,false
    a.M.toggle=function() p.opens+=1 end
    local run=a.M.run_actions
    a.M.run_actions=function()
        p.updates+=1
        if p.broken then error("made up") end
        return run()
    end
    -- One frame of VISE: every handler on its own. One that is stopped is never called again.
    function p.run(n)
        for _=1,n do
            for i,f in callbacks.ticks do
                if not p.stopped[i] then f(0.04) end
            end
        end
    end
    function p.said(text) return string.find(table.concat(p.logs,"\n"),text,1,true)~=nil end
    function p.shows(text)
        p.drawn={}
        callbacks.hud()
        return string.find(table.concat(p.drawn,"\n"),text,1,true)~=nil
    end
    function p.shortcut()
        local n=p.opens
        p.keys[0x72]=true p.run(2) p.keys[0x72]=nil p.run(2)
        return p.opens==n+1
    end
    p.run(20)
    assert(a.cfg.menu_vk==0)
    a.cfg.menu_vk=F1
    p.keys[F1]=true p.run(2) p.keys[F1]=nil p.run(2)
    assert(p.opens==0,"F1 must never open the menu")
    a.cfg.menu_vk=0x72
    assert(a.S.tracked[h] and p.mx==100200 and p.shortcut() and p.freed==0)
    return a,p
end

do
    local a,p=start()
    local spare=#callbacks.ticks
    check("There are stand-ins",spare>=3)
    local n=p.updates
    p.run(50)
    check("Only one works at a time",p.updates-n==50)
    for i=1,spare-2 do
        p.stopped[i]=true
        p.run(4)
        assert(p.freed==i,"Nobody was let go")
        p.run(100)
        assert(a.S.tracked[h] and p.mx==100200 and p.shortcut(),"It didn't start again")
        n=p.updates
        p.run(10)
        assert(p.updates-n==10)
    end
    check("Each time VISE stops it, everyone gets their own health back and it starts again",p.said("It starts again by itself"))
    check("The menu key works each time",p.opens==spare-1)
    a.M.paused,p.scale=true,0.02 -- the menu is open
    p.stopped[spare-1]=true
    p.run(4)
    check("The last one lets everyone go for good",p.mx==200 and p.hp==200 and not a.S.tracked[h] and a.S.count==0)
    check("The game doesn't stay frozen",p.scale==1 and not a.M.paused)
    check("It says so on the screen",p.shows("Agii's Euphoria stopped because of an error") and p.said("Agii's Euphoria stopped."))
    p.run(200)
    check("Nobody is touched any more",p.mx==200 and not p.shortcut() and p.shows("stopped because of an error"))
    p.run(700)
    check("And the message goes away",not p.shows("stopped because of an error"))
end
do
    local a,p=start()
    p.broken=true
    p.run(1)
    p.broken=false
    check("An error lets everyone go and is written down once",p.freed==1 and p.mx==200 and p.said("an update failed"))
    p.run(100)
    check("Then it carries on",a.S.tracked[h]~=nil and p.shortcut() and not p.shows("error"))
    p.broken=true
    p.run(40)
    check("One that keeps coming is on the screen",p.shows("has an error and can't run right now"))
    local n=p.updates
    p.run(610)
    check("It tries again now and then ("..p.updates-n.." times in 25 seconds)",p.updates-n>=8 and p.updates-n<=12)
    p.broken=false
    p.run(200)
    check("And works again once the error is gone",a.S.tracked[h]~=nil and p.mx==100200 and p.shortcut() and not a.C.stalled
        and not p.shows("can't run right now"))
    local lines=0
    for _,s in p.logs do if string.find(s,"an update failed",1,true) then lines+=1 end end
    check("Without filling the log",lines==1)
end
print(passed,"stand-by checks passed")
