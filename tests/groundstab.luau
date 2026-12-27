-- Stabbing someone on the ground: the game's stomp becomes its own stab when you hold a blade. The game is made up here:
-- it plays your moves, takes the mod's request, takes it only one way, or never does.
local function boot()
-- INSERT SCRIPT
    return {S=S,T=T,U=U,N=N,W=W,B=B,F=F,H=H,Scan=Scan,K=K,M=M,C=C,cfg=cfg,defaults=DEFAULTS}
end

local passed=0
local function check(label,ok)
    assert(ok,label)
    passed+=1
    print("PASS",label)
end
local player=string.rep("p",16)
local function id(i) return string.format("%016d",i) end
local HEAD,CHEST,PELVIS,LEG,HAND=0x34C53E77,0xF242374F,0x8133DE19,0x3314F242,0xB35ABA83
local STOMP={0x8E106171,0xDE10F0E9,0x313D3654}
local STAB={0x01181B90,0x52B73ECD,0x73267FAB}
local CHOP={0x0C342F4E,0xFA588B97,0x2DE272AA}
local KNIFE,MACHETE,CLEAVER,BAT,FISTS,PISTOL=0x3DEF9F33,0xED6E6008,0xD5B28DE0,0xA856495A,0xA2719263,0x1B06D571

-- how: way (the only value of the first switch it takes; "none": never), hits (the stab lands), bone, stuck (holds you
-- until your tasks are cleared), broken (the call itself fails)
local function start(options,how)
    data,callbacks,calls,replies={},{},{},{}
    how=how or {}
    local w={logs={},people={},order={},asks={},packs={},pools=0,drops=0,hurt={},cleared=0,questions=0,
        move=0,ends=0,speed=0,keys={},hand={0,0.8,0.4}}
    local a
    vise.native.available=function()return true end
    vise.log=function(s)table.insert(w.logs,s)end
    vise.input.is_down=function(k)return w.keys[k]==true end
    local function low(p)return p.lying==true or p.hp<=0 end
    local function get(name,f)replies[name]=function(k,...)local p=w.people[k] if p then return f(p,...) end return false end end
    replies["PLAYER::PLAYER_PED_ID"]=function()return player end
    get("PED::IS_PED_HUMAN",function()return true end)
    replies["ENTITY::DOES_ENTITY_EXIST"]=function(k)local p=w.people[k] return p==nil or p.gone~=true end
    get("ENTITY::IS_ENTITY_DEAD",function(p)return p.hp<=0 end)
    get("PED::IS_PED_DEAD_OR_DYING",function(p)return p.hp<=0 end)
    replies["ENTITY::GET_ENTITY_COORDS"]=function(k)local p=w.people[k] if not p then return 0,0,1 end return p.x,p.y,if low(p) then 0.3 else 1 end
    replies["ENTITY::GET_ENTITY_VELOCITY"]=function()return 0,0,0 end
    replies["ENTITY::GET_ENTITY_ROTATION_VELOCITY"]=function()return 0,0,0 end
    replies["ENTITY::GET_ENTITY_SPEED"]=function(k)return if k~=player then 0 elseif w.free and w.free() then 1.5 else w.speed end
    replies["ENTITY::GET_ENTITY_FORWARD_VECTOR"]=function()return 0,1,0 end
    replies["ENTITY::GET_ENTITY_HEIGHT_ABOVE_GROUND"]=function(k)local p=w.people[k] return if p and low(p) then 0.3 else 1 end
    replies["ENTITY::GET_ENTITY_HEALTH"]=function(k)local p=w.people[k] return if p then p.hp else 200 end
    replies["ENTITY::GET_ENTITY_MAX_HEALTH"]=function(k)local p=w.people[k] return if p then p.mx else 200 end
    get("ENTITY::SET_ENTITY_HEALTH",function(p,v)if p.hp>0 then p.hp=math.min(v,p.mx) end end)
    get("ENTITY::SET_ENTITY_MAX_HEALTH",function(p,v)p.mx=v p.hp=math.min(p.hp,v) end)
    replies["PED::SET_PED_MAX_HEALTH"]=replies["ENTITY::SET_ENTITY_MAX_HEALTH"]
    get("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ENTITY",function(p,by)return by==player and p.rec==true end)
    get("ENTITY::CLEAR_ENTITY_LAST_DAMAGE_ENTITY",function(p)p.rec=false end)
    get("ENTITY::GET_ENTITY_CAN_BE_DAMAGED",function()return true end)
    replies["ENTITY::GET_ENTITY_PROOFS"]=function()return 0 end
    replies["PED::GET_PED_RELATIONSHIP_GROUP_HASH"]=function()return 0xF50C2F4A end
    replies["PED::GET_PED_CONFIG_FLAG"]=function()return false end
    get("PED::GET_PED_LAST_DAMAGE_BONE",function(p,out)buffer.writeu32(out,0,p.bone)return true end)
    replies["PED::GET_PED_BONE_COORDS"]=function(k,b)
        if b<0 then b+=4294967296 end
        if k==player then
            if b==HAND then return w.hand[1],w.hand[2],w.hand[3] end
            return 0,0,1
        end
        local p=w.people[k]
        if not p then return 0,0,1 end
        if not low(p) then return p.x,p.y,if b==HEAD then 1.6 else 1 end
        return p.x+(if b==HEAD then 0.7 elseif b==CHEST then 0.3 elseif b==PELVIS then 0 else -0.6),p.y,0.3
    end
    get("PED::IS_PED_RAGDOLL",function(p)return p.lying==true end)
    get("PED::_REQUEST_RAGDOLL_FOR_PED",function(p)p.lying=true return true end)
    replies["PED::APPLY_PED_DAMAGE_PACK"]=function(k,pack,amount)table.insert(w.packs,{k,pack,amount}) end
    replies["GRAPHICS::_ADD_BLOOD_POOLS_FOR_PED"]=function()w.pools+=1 end
    replies["GRAPHICS::_ADD_BLOOD_POOL_AT_COORDS_WITH_PARAMS"]=function()w.drops+=1 end
    -- your moves
    replies["PED::IS_PED_PERFORMING_MELEE_ACTION"]=function(k,_,move)
        if k~=player then return false end
        w.questions+=1
        local on=w.move~=0 and a.S.now<w.ends
        return on and (move==0 or move==w.move)
    end
    replies["PED::GET_MELEE_TARGET_FOR_PED"]=function()return w.aim or string.rep("\0",16) end
    replies["TASK::TASK_PUT_PED_DIRECTLY_INTO_MELEE"]=function(b)
        if how.broken then return false end
        local r={who=buffer.readstring(b,0,16),whom=buffer.readstring(b,16,16),way=buffer.readu8(b,0x20),now=buffer.readu8(b,0x21),
            move=buffer.readu32(b,0x24),size=buffer.len(b),t=a.S.now}
        table.insert(w.asks,r)
        if how.way~=nil and how.way~=r.way then return end
        w.next={at=a.S.now+(how.delay or 0.03),move=r.move,whom=r.whom}
    end
    get("PED::APPLY_DAMAGE_TO_PED",function(p,v,_,by,_,weapon)table.insert(w.hurt,{v,by,weapon}) p.hp=math.max(0,p.hp-v) p.rec=true end)
    replies["TASK::CLEAR_PED_TASKS"]=function(k)if k==player then w.cleared+=1 w.held=false end end

    a=boot()
    w.a=a
    local c=a.cfg
    c.enabled,c.tough_on,c.log_hits,c.game_down=true,false,true,0
    c.survive_chance,c.crit_fatal,c.crit_min_s,c.crit_max_s,c.spine_on,c.heart_chance=1,1,60,60,false,0
    c.artery_chance,c.neck_artery,c.kill_anyone,c.revive_on,c.downed_finish,c.fall_on=0,0,false,false,0,false
    for k,v in options or {} do c[k]=v end
    local s=a.S
    s.now,s.real,s.player,s.weapon_cls,s.weapon=10,10,player,"blade",KNIFE
    s.shot_t,s.melee_t,s.px,s.py,s.pz=-10,-10,0,0,1

    function w.step(dt)
        dt=dt or 0.04
        s.now+=dt s.real+=dt s.dtw=dt
        local n=w.next
        if n and s.now>=n.at then
            w.next=nil
            w.move,w.ends,w.strike,w.whom=n.move,s.now+1.1,s.now+0.45,n.whom
            if how.stuck then w.held=true end
        end
        if w.strike and s.now>=w.strike then
            w.strike=nil
            local p=w.people[w.whom]
            if p and p.hp>0 and how.hits~=false then p.hp=math.max(0,p.hp-45) p.rec,p.bone=true,how.bone or LEG end
        end
        for _,p in w.order do
            local t=s.tracked[p.h]
            if t then t.dtw=dt a.U.ped(t) end
        end
        a.B.update_corpses()
        table.clear(s.pushes)
    end
    function w.run(seconds)
        for _=1,math.floor(seconds/0.04+0.5) do w.step() end
    end
    -- you press attack over someone on the ground, and the game picks its stomp
    function w.stomp(i,aim)
        w.move,w.ends,w.strike,w.next,w.aim=STOMP[i or 1],s.now+0.9,nil,nil,aim
    end
    function w.add(x,y,state)
        local p={hp=200,mx=200,x=x or 0,y=y or 0.8,bone=CHEST,lying=false}
        table.insert(w.order,p)
        p.h=id(#w.order)
        w.people[p.h]=p
        function p.t()return s.tracked[p.h] end
        a.T.track(p.h)
        if state=="down" then
            w.run(0.2)
            p.lying=true
            a.W.start_downed(p.t(),"bleed",CHEST,true)
        elseif state=="dead" then
            w.run(0.2)
            p.lying=true
            p.hp=0
            w.run(0.2)
        end
        return p
    end
    function w.said(text)return string.find(table.concat(w.logs,"\n"),text,1,true)~=nil end
    return w,a
end

-- Someone who's down ------------------------------------------------------------------------------------------
do
    local w,a=start()
    check("On from the start",a.defaults.stab_down==true)
    local p=w.add(0,0.8,"down")
    check("Down, and watched",p.t()~=nil and p.t().state=="downed")
    w.run(1)
    check("Nothing is asked while you do nothing",#w.asks==0)
    w.stomp(1,p.h)
    w.step()
    local r=w.asks[1]
    check("A stomp becomes a stab at once: you, at them",#w.asks==1 and r.who==player and r.whom==p.h and r.size==0x50)
    check("The game's own stab, right away, as your move",r.move==STAB[1] and r.now==1 and r.way==1)
    local before=p.t().wounds
    w.run(0.8)
    check("Asked for once",#w.asks==1 and w.said("the game took it (way 1)"))
    check("The game's own hit wounds them",p.t()~=nil and p.t().wounds==before+1 and #w.hurt==0)
    w.run(1)
    check("Nothing on top of it",#w.hurt==0 and #w.asks==1 and a.T.Gs.now==nil)
    w.stomp(2,p.h) w.run(1.6)
    w.stomp(3,p.h) w.run(1.6)
    check("Each stomp has its own stab",#w.asks==3 and w.asks[2].move==STAB[2] and w.asks[3].move==STAB[3])
end
do
    local w,a=start({downed_finish=1})
    local p=w.add(0,0.8,"down")
    local n=0
    while p.t()~=nil and n<8 do n+=1 w.stomp(1,p.h) w.run(1.4) end
    check("A few stabs kill someone on the ground",p.t()==nil and p.hp<=0 and n<=6)
    local kills=a.S.stats.kills
    local packs=#w.packs
    w.stomp(1,p.h) w.run(1.4)
    check("The body can be stabbed on",#w.packs>packs and w.asks[#w.asks].whom==p.h)
    check("And doesn't count twice",a.S.stats.kills==kills)
end

-- The dead ----------------------------------------------------------------------------------------------------
do
    local w,a=start()
    local p=w.add(0,0.8,"dead")
    check("Dead, a body the mod knows",p.t()==nil and #a.S.corpses==1)
    local c=a.S.corpses[1]
    table.clear(w.packs)
    local pools,drops=w.pools,w.drops
    w.hand={0.3,0.8,0.4}
    w.stomp(1,p.h)
    w.run(0.3)
    check("No blood before the blade is down",#w.asks==1 and #w.packs==0)
    w.run(0.4)
    check("Then the wound, where your hand is",#w.packs==1 and w.packs[1][1]==p.h and c.spots.chest==2 and w.said("a body, chest (1 so far)"))
    check("And blood beside it",w.drops==drops+1)
    check("Nothing hurts the dead",#w.hurt==0)
    w.run(1)
    w.hand={0.7,0.8,0.4}
    w.stomp(1,p.h) w.run(1.5)
    check("The head, when that's under your hand",c.spots.head==2)
    check("After the second one a pool spreads",w.pools==pools+1)
    for _=1,20 do w.stomp(1,p.h) w.run(1.3) end
    check("Blood has an end",#w.packs<=12 and w.pools<=pools+3 and #w.asks==22)
end
do
    local w,a=start({blood_on=false})
    local p=w.add(0,0.8,"dead")
    table.clear(w.packs)
    local drops=w.drops
    w.stomp(1,p.h) w.run(1.4)
    check("Blood off: the stab without blood",#w.asks==1 and #w.packs==0 and w.drops==drops)
end
do
    local w,a=start()
    local p=w.add(0,0.8,"dead")
    a.S.corpses[1]=nil a.S.corpse_set[p.h]=nil
    table.clear(w.packs)
    w.stomp(1,p.h) w.run(1.4)
    check("A body the mod doesn't know bleeds too",#w.asks==1 and #w.packs==1 and #a.S.corpses==0)
end

-- Who it goes to ----------------------------------------------------------------------------------------------
do
    local w,a=start()
    local body=w.add(0,0.7,"dead")
    local foe=w.add(1.2,1.2)
    w.stomp(1,foe.h) w.step()
    check("The game aims at someone on their feet: the one on the ground gets it",#w.asks==1 and w.asks[1].whom==body.h)
end
do
    local w,a=start()
    local far=w.add(0,1.9,"down")
    local near=w.add(0.3,0.6,"down")
    w.stomp(1) w.step()
    check("Without a word from the game: the nearest one who lies there",#w.asks==1 and w.asks[1].whom==near.h)
    check("Two people down, one stab",far.t().wounds==0)
end
do
    local w,a=start()
    w.add(0,6,"down")
    w.stomp(1) w.run(1)
    check("Nobody within reach: the stomp stays",#w.asks==0)
end
do
    local w,a=start()
    local p=w.add(0,0.8,"down")
    a.C.blocked=function(h)return h==p.h end
    w.stomp(1,p.h) w.run(1)
    check("Someone the mod has to leave alone: the stomp stays",#w.asks==0)
end

-- What you hold -----------------------------------------------------------------------------------------------
for weapon,name in {[MACHETE]="A machete",[CLEAVER]="A cleaver"} do
    local w,a=start()
    local p=w.add(0,0.8,"down")
    a.S.weapon=weapon
    for i=1,3 do w.stomp(i,p.h) w.run(1.5) end
    check(name.." chops",#w.asks==3 and w.asks[1].move==CHOP[1] and w.asks[2].move==CHOP[2] and w.asks[3].move==CHOP[3])
end
for name,v in {["Bare hands"]={"fist",FISTS},["A bat"]={"blunt",BAT},["A gun"]={"gun",PISTOL}} do
    local w,a=start()
    local p=w.add(0,0.8,"down")
    a.S.weapon_cls,a.S.weapon=v[1],v[2]
    w.questions=0
    w.stomp(1,p.h) w.run(1)
    check(name..": stomp as always",#w.asks==0)
end
do
    local w,a=start({stab_down=false})
    local p=w.add(0,0.8,"down")
    w.stomp(1,p.h) w.run(1)
    check("Switched off: stomp as always",#w.asks==0)
    a.cfg.stab_down=true
    a.S.in_vehicle=true
    w.stomp(1,p.h) w.run(1)
    check("Not from a car",#w.asks==0)
    a.S.in_vehicle=false
    a.C.mode="pause"
    w.stomp(1,p.h) w.run(1)
    check("Not while the mod rests",#w.asks==0)
    a.C.mode=nil
    w.stomp(1,p.h) w.run(1)
    check("And again after that",#w.asks==1)
end

-- The game says no, or half -----------------------------------------------------------------------------------
do
    local w,a=start(nil,{way=0})
    local p=w.add(0,0.8,"down")
    w.stomp(1,p.h) w.run(0.9)
    check("Doesn't take it one way: the other one, on the same stomp",#w.asks==2 and w.asks[1].way==1 and w.asks[2].way==0)
    check("And that's written down",w.said("the game took it (way 2)"))
    w.run(1)
    w.stomp(1,p.h) w.run(1.5)
    check("It stays with the way that works",#w.asks==3 and w.asks[3].way==0 and a.T.Gs.missed==0)
end
do
    local w,a=start(nil,{way=7})
    local p=w.add(0,0.8,"down")
    for _=1,8 do w.stomp(1,p.h) w.run(1.4) end
    check("Never takes it: four tries, then stomps stay",#w.asks==4 and a.T.Gs.off and w.said("the game doesn't take it; stomps stay"))
    check("And nobody is hurt by it",#w.hurt==0 and p.t().wounds==0)
end
do
    local w,a=start(nil,{broken=true})
    local p=w.add(0,0.8,"down")
    vise.native.call=function(name,sig,...)
        if name=="TASK::TASK_PUT_PED_DIRECTLY_INTO_MELEE" then error("no such call") end
        calls[name]=table.pack(...)
        if replies[name] then return replies[name](...) end
        return false
    end
    w.stomp(1,p.h) w.run(1)
    check("The call itself fails: off, and it says so",a.T.Gs.off and w.said("doesn't work here"))
    vise.native.call=function(name,sig,...)
        calls[name]=table.pack(...)
        if replies[name] then return replies[name](...) end
        return false
    end
end
do
    local w,a=start(nil,{hits=false})
    local p=w.add(0,0.8,"down")
    w.stomp(1,p.h) w.run(1.0)
    check("The blade goes past them: not before the move is over",#w.hurt==0)
    w.run(0.8)
    check("Then it counts all the same, once, as your knife",#w.hurt==1 and w.hurt[1][1]==45 and w.hurt[1][2]==player and w.hurt[1][3]==KNIFE)
    check("And wounds them",p.t().wounds==1)
    w.run(2)
    w.stomp(1,p.h) w.run(0.4)
    p.y=9
    w.run(2)
    check("Not if they aren't there any more",#w.hurt==1)
end

-- Your own legs ----------------------------------------------------------------------------------------------
do
    local w,a=start(nil,{stuck=true})
    local p=w.add(0,0.8,"down")
    local stick=0
    w.free=function()return not w.held and (w.keys.W or stick>0.5) and a.S.now>w.ends end -- you walk when nothing holds you
    w.stomp(1,p.h) w.run(1.3)
    w.run(3)
    check("Standing there on purpose is fine",w.cleared==0 and not a.T.Gs.off)
    w.stomp(1,p.h) w.run(1.3)
    w.keys.W=true
    w.run(1.0)
    check("You want to walk: it waits a moment",w.cleared==0)
    w.run(0.6)
    check("You can't: the game is told to let go of you",w.cleared==1 and w.said("you couldn't walk off afterwards") and not a.T.Gs.off)
    check("Told once, and you walk",a.T.Gs.stuck==1 and a.T.Gs.over==nil)
    w.keys.W=nil
    w.run(2)
    w.stomp(1,p.h) w.run(1.3)
    stick=0.2
    vise.input.pad_axis=function(axis)return if axis=="LY" then -stick else 0 end
    w.run(1.5)
    check("A stick at rest isn't walking",w.cleared==1)
    stick=0.9
    w.run(1.6)
    vise.input.pad_axis=nil
    check("Twice, with the stick this time: stomps stay from then on",w.cleared==2 and a.T.Gs.off)
    local n=#w.asks
    w.stomp(1,p.h) w.run(1)
    check("No more of it",#w.asks==n)
end
do
    local w,a=start()
    local p=w.add(0,0.8,"down")
    w.stomp(1,p.h) w.run(1.3)
    w.keys.W=true
    w.run(0.4)
    w.speed=1.6
    w.run(3)
    check("You walk off: all is well",w.cleared==0 and a.T.Gs.over==nil)
end

for _,case in {"wall","car"} do
    local w,a=start()
    local p=w.add(0,0.8,"down")
    replies["PED::IS_PED_GETTING_INTO_A_VEHICLE"]=function(k)return k==player and case=="car" end
    for _=1,3 do
        w.stomp(1,p.h) w.run(1.3)
        w.keys.W=true
        w.run(4.5)
        w.keys.W=nil
    end
    if case=="wall" then
        check("A wall in front of you: told once each time, and the stab stays on",w.cleared==3 and a.T.Gs.stuck==0 and not a.T.Gs.off)
    else
        check("Getting into a car isn't cut off",w.cleared==0 and not a.T.Gs.off)
    end
end

-- An error in it doesn't stop the mod
do
    local w,a=start()
    local p=w.add(0,0.8,"down")
    replies["PED::GET_MELEE_TARGET_FOR_PED"]=function()return p.h end
    local was=a.T.on_ground
    a.N.is_dead=function()error("broken") end
    w.stomp(1,p.h)
    a.B.update_corpses()
    check("An error in it only switches it off",a.T.Gs.off and w.said("stab on the ground failed"))
end
print("PASS All "..passed.." stab checks")
