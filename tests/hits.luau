-- First hits in a crowd, quick follow-up shots and Kill anyone, against a small simulated person.
local function boot()
-- INSERT SCRIPT
    return {S=S,T=T,U=U,N=N,H=H,W=W,Rl=Rl,Scan=Scan,K=K,cfg=cfg}
end

local passed=0
local function check(label,ok)
    assert(ok,label)
    passed+=1
    print("PASS",label)
end
local player=string.rep("p",16)
local function id(i) return string.format("%016d",i) end
local h=id(1)
local GOD,CAN,ONLY="ENTITY::SET_ENTITY_INVINCIBLE","ENTITY::SET_ENTITY_CAN_BE_DAMAGED_BY_RELATIONSHIP_GROUP",
    "ENTITY::SET_ENTITY_ONLY_DAMAGED_BY_RELATIONSHIP_GROUP"

local function start(options)
    data,callbacks,calls,replies={},{},{},{}
    local p={hp={},mx={},rec={},dead={},logs={},records=true,armour=0,writes={},gods=0,asked=0}
    vise.native.available=function()return true end
    vise.log=function(s)table.insert(p.logs,s)end
    replies["PLAYER::PLAYER_PED_ID"]=function()return player end
    replies["PED::IS_PED_HUMAN"]=function()return true end
    replies["ENTITY::DOES_ENTITY_EXIST"]=function()return true end
    replies["ENTITY::IS_ENTITY_DEAD"]=function(k)return p.dead[k]==true end
    replies["ENTITY::GET_ENTITY_COORDS"]=function(k)return if k==player then 0 else 6,0,1 end
    replies["ENTITY::GET_ENTITY_FORWARD_VECTOR"]=function()return 0,1,0 end
    replies["ENTITY::GET_ENTITY_HEIGHT_ABOVE_GROUND"]=function()return 1 end
    replies["ENTITY::GET_ENTITY_HEALTH"]=function(k)return p.hp[k] or 200 end
    replies["ENTITY::GET_ENTITY_MAX_HEALTH"]=function(k)return p.mx[k] or 200 end
    replies["ENTITY::SET_ENTITY_HEALTH"]=function(k,n)p.hp[k]=n p.writes[k]=(p.writes[k] or 0)+1 end
    replies["ENTITY::SET_ENTITY_MAX_HEALTH"]=function(k,n)p.mx[k]=n end
    replies["PED::SET_PED_MAX_HEALTH"]=function(k,n)p.mx[k]=n end
    replies["ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ENTITY"]=function(k,by)
        p.asked+=1
        return by==player and p.rec[k]==true
    end
    replies["ENTITY::CLEAR_ENTITY_LAST_DAMAGE_ENTITY"]=function(k)p.rec[k]=false end
    replies["ENTITY::GET_ENTITY_CAN_BE_DAMAGED"]=function()return true end
    replies["ENTITY::GET_ENTITY_PROOFS"]=function()return 0 end
    replies["PED::GET_PED_RELATIONSHIP_GROUP_HASH"]=function()return 0xF50C2F4A end
    replies["PED::_GET_PED_TOTAL_ARMOUR"]=function()return p.armour end
    replies["PED::_REQUEST_RAGDOLL_FOR_PED"]=function()return true end
    replies["PED::GET_PED_GROUP_INDEX"]=function()return string.rep("g",16) end
    replies["PED::IS_PED_GROUP_MEMBER"]=function()return p.ally==true end
    replies[GOD]=function(_,on)p.god=on if on then p.gods+=1 end end
    replies[CAN]=function(_,on)p.group=not on end
    replies[ONLY]=function(_,on)p.only=on end
    local a=boot()
    a.cfg.enabled,a.cfg.guard_on,a.cfg.tough_on,a.cfg.log_hits=true,false,false,true
    a.cfg.game_down=0 -- the game's own disabled state has its own tests
    a.cfg.bleed_on,a.cfg.fx_on=false,false
    for k,v in options or {} do a.cfg[k]=v end
    local s=a.S
    s.now,s.real,s.player,s.weapon_cls,s.gun=10,10,player,"gun",1
    s.shot_t,s.melee_t,s.px,s.py,s.pz=-10,-10,0,0,1
    a.T.track(h)
    local t=assert(s.tracked[h])
    p.spare=p.god or p.group or p.only
    -- the game's side of one shot (or blow) landing
    function p.land(damage)
        if s.weapon_cls=="gun" then s.shot_t=s.now else s.melee_t=s.now end
        if p.god or p.group or p.only or p.deep then p.rec[h]=p.records or p.rec[h] return end
        if p.armour>0 then p.armour=math.max(0,p.armour-damage) p.rec[h]=true return end
        p.hp[h]-=damage
        p.rec[h]=true
    end
    function p.run(seconds)
        for _=1,math.floor(seconds*50+0.5) do
            s.now+=0.02 s.real+=0.02
            if s.tracked[h]==t then a.U.ped(t) end
        end
    end
    function p.shoot(n,gap,damage)
        for _=1,n do
            a.Scan.on_h,a.Scan.on_t=if p.miss then nil else h,s.now
            p.land(damage or 40)
            p.run(gap or 0.3)
        end
    end
    function p.said(text)return string.find(table.concat(p.logs,"\n"),text,1,true)~=nil end
    p.run(0.1)
    table.clear(p.writes)
    return a,p,t
end
local function health(a,p)return p.hp[h]-a.S.tracked[h].buffer end

-- Kill anyone: god mode -------------------------------------------------------------------------------
do
    local a,p,t=start({kill_anyone=true})
    p.god=true
    p.run(5)
    check("Nobody's god mode is touched without a hit",p.god and p.asked==0 and t.inv==0)
    p.shoot(1)
    check("One recorded hit is enough",p.god==false and t.inv==1 and p.said("god mode comes off"))
    check("That hit counts and gets a reaction",p.hp[h]-t.buffer<200 and p.said("hit (watch): gun"))
    local hp=p.hp[h]
    p.run(1)
    p.shoot(1,0.1,40)
    check("The next one hurts them the normal way",p.hp[h]<hp and t.hurt and t.inv==1)
    a.cfg.kill_anyone=false
    p.run(2)
    check("Switching off gives god mode back",p.god==true and p.gods==1 and not t.unprot)
    a.cfg.kill_anyone=true
    p.run(2)
    check("Switching on again takes it off at once",p.god==false and t.inv==1)
end
do
    local a,p,t=start({kill_anyone=true})
    p.god,p.records=true,false
    p.shoot(3)
    check("Without a damage record three shots aren't enough",p.god and t.inv==0)
    p.shoot(1,0.1)
    check("The fourth shot with them in the sights is",p.god==false and t.inv==1 and p.hp[h]-t.buffer<200)
    a.Rl.restore(t)
    check("A guess is never turned into god mode",p.god==false and p.gods==0)
    a,p,t=start({kill_anyone=true})
    p.god,p.records=true,false
    p.shoot(5)
    a.Rl.restore(t)
    check("Unless the next shot proved it",p.gods==1)
end
do
    local a,p,t=start({kill_anyone=true})
    p.god,p.records,p.miss=true,false,true
    p.shoot(12)
    check("Shots at someone else say nothing about them",p.god and t.inv==0)
    a,p,t=start({kill_anyone=true})
    p.shoot(1,0.3,10)
    p.deep=true
    p.shoot(10)
    check("Someone your shots do hurt is never opened",t.inv==0 and p.god==nil and p.gods==0)
    a,p,t=start({kill_anyone=true})
    p.armour=100
    p.run(1.1)
    p.shoot(2,0.3,30)
    check("A vest isn't protection from you",t.inv==0 and p.god==nil and t.vest==40)
    p.shoot(2,0.3,30)
    p.run(1)
    check("The shot that uses it up isn't either",p.armour==0 and t.inv==0 and t.vest==0)
    p.shoot(1,0.3,30)
    check("After that they're hurt as usual",t.inv==0 and t.hurt)
    a,p,t=start({kill_anyone=true})
    p.armour,p.god=100,true
    p.run(1.1)
    p.shoot(1)
    check("God mode under a vest is still found",p.god==false and t.inv==1 and p.armour==100)
    a,p,t=start({kill_anyone=true})
    p.records,p.god=false,true
    p.shoot(3)
    p.run(9)
    p.shoot(1)
    check("Shots from long ago don't add up",p.god==true and t.duds==1)
end
do
    local a,p,t=start({kill_anyone=true})
    t.grace_until=a.S.now+0.1
    p.hp[h]-=20
    p.rec[h]=true
    p.run(0.2)
    a.S.shot_t=a.S.now
    p.run(1)
    check("An old damage record isn't a new hit",t.inv==0 and not t.hurt and p.god==nil and not p.rec[h])
    p.god=true
    a.S.shot_t=a.S.now
    p.run(0.5)
    check("Shots that miss leave god mode alone",p.god==true and t.inv==0)
end
do
    local a,p,t=start({kill_anyone=true})
    p.group=true
    p.shoot(1)
    check("A group limit first looks like god mode",t.inv==1 and p.group)
    t.state,t.grace_until="watch",0
    p.shoot(1)
    check("Then the limit comes off",t.inv==2 and p.group==false and p.only==false)
    a.Rl.restore(t)
    check("And goes back with Kill anyone off",p.group==true and p.gods==0)
    a,p,t=start({kill_anyone=true})
    p.deep=true
    for _=1,3 do p.shoot(1) t.state,t.grace_until="watch",0 end
    check("If nothing helps, the mod takes the health itself",t.inv==3 and p.hp[h]-t.buffer<200
        and p.said("the mod takes the health itself"))
    local hp=p.hp[h]
    p.hp[h],t.last_hp=t.buffer+200,t.buffer+200
    p.shoot(1)
    check("On every hit from then on",p.hp[h]<t.buffer+200 and t.inv==3)
end
do
    local a,p,t=start({kill_anyone=true})
    a.S.weapon_cls,p.god="fist",true
    p.shoot(2)
    check("Two blocked punches prove nothing",p.god and t.inv==0)
    p.shoot(1)
    check("Three in a row do",p.god==false and t.inv==1)
    a,p,t=start({kill_anyone=true})
    p.god,p.ally=true,true
    p.shoot(8)
    check("People at your side stay protected",p.god and t.inv==0)
    a.cfg.kill_allies=true
    p.run(1.1)
    p.shoot(1)
    check("Unless Allies too is on",p.god==false)
    a,p,t=start({kill_anyone=false})
    p.god=true
    p.shoot(8)
    check("With the switch off nothing is read or changed",p.god and p.asked==0 and t.inv==0)
    a,p,t=start({kill_anyone=true})
    p.god=true
    a.S.in_vehicle,a.S.veh_speed,a.S.weapon_cls=true,15,"fist"
    p.rec[h]=false
    p.run(0.2)
    p.rec[h]=true
    p.run(0.3)
    check("Running them over counts as well",p.god==false and t.inv==1)
end
do
    local a,p,t=start({kill_anyone=true})
    p.god=true
    p.shoot(1)
    p.run(1)
    a.T.forget(t,true,"idle")
    check("Someone let go gets their god mode back",p.god==true and not a.S.tracked[h])
    a.T.track(h)
    t=a.S.tracked[h]
    a.U.ped(t)
    check("Watched again, it comes off right away",p.god==false and t.inv==1)
end

-- Quick follow-up shots -------------------------------------------------------------------------------
do
    local a,p,t=start()
    a.W.start_downed(t,"gut",nil,false)
    replies["PED::IS_PED_RAGDOLL"]=function()return true end
    t.last_hp=p.hp[h]
    local wounds,n=t.wounds,#p.logs
    a.S.now+=0.1
    p.land(40)
    a.U.ped(t)
    check("Shot again while still falling: the wound counts",t.wounds==wounds+1 and t.state=="downed"
        and string.find(p.logs[#p.logs],"hit (downed): gun",1,true)~=nil)
    a.S.now+=0.1
    p.hp[h]-=30
    a.U.ped(t)
    check("The fall itself is no wound",t.wounds==wounds+1)
    a,p,t=start()
    t.grace_until=a.S.now+0.8
    p.land(60)
    a.U.ped(t)
    check("Back on their feet and shot at once: a full reaction",p.said("hit (watch): gun"))
    a,p,t=start()
    t.grace_until=a.S.now+0.8
    a.S.shot_t=a.S.now
    p.hp[h]-=30
    a.U.ped(t)
    check("But not for a stumble while you shoot someone else",t.state=="watch" and not p.said("hit ("))
end

-- First hits in a crowd -------------------------------------------------------------------------------
do
    local a,p=start()
    for i=2,a.K.MAX_TRACKED do
        a.S.now+=0.01
        a.T.track(id(i))
    end
    check("The list is full",a.S.count==a.K.MAX_TRACKED)
    a.T.track(id(90))
    check("A passer-by has to wait",not a.S.tracked[id(90)])
    a.T.track(id(90),true)
    check("The person you aim at gets the oldest bystander's place",a.S.tracked[id(90)] and not a.S.tracked[h]
        and a.S.count==a.K.MAX_TRACKED and p.hp[h]==200 and p.mx[h]==200)
    for _,t in a.S.tracked do t.wounds=1 end
    a.T.track(id(91),true)
    check("Nobody wounded is let go for it",not a.S.tracked[id(91)] and a.S.count==a.K.MAX_TRACKED)
    -- someone in the full list is killed outright
    local t=a.S.tracked[id(90)]
    replies["ENTITY::IS_ENTITY_A_MISSION_ENTITY"]=function()return false end
    replies["PED::GET_PED_SOURCE_OF_DEATH"]=function()return player end
    replies["PED::RESURRECT_PED"]=function(k)p.dead[k]=false end
    replies["PED::REVIVE_INJURED_PED"]=ignore
    a.cfg.revive_on,a.cfg.survive_chance=true,1
    p.hp[id(90)],p.dead[id(90)],p.rec[id(90)],a.S.shot_t=0,true,true,a.S.now
    a.U.ped(t)
    t=a.S.tracked[id(90)]
    check("The revive catch works with a full list",t and not p.dead[id(90)] and a.S.count==a.K.MAX_TRACKED)
    check("The shot that killed them isn't counted again",not p.rec[id(90)] and t.last_hp>=p.hp[id(90)])
end
do
    local a,p=start()
    local n=id(7)
    p.hp[n],p.rec[n],a.S.shot_t=130,true,a.S.now
    a.T.track(n,true)
    local t=assert(a.S.tracked[n])
    a.U.ped(t)
    check("A shot that landed just before still counts",p.hp[n]<t.buffer+200 and p.said("hit (watch): gun")
        and p.said("(game 70)"))
    a,p=start()
    p.hp[n],a.S.shot_t=130,a.S.now
    a.T.track(n,true)
    t=assert(a.S.tracked[n])
    a.U.ped(t)
    check("An old wound isn't your hit",t.state=="watch" and not p.said("hit ("))
    a,p=start()
    p.hp[n],p.rec[n],a.S.shot_t=130,true,a.S.now-3
    a.T.track(n,true)
    a.U.ped(a.S.tracked[n])
    check("Nor is one from seconds ago",a.S.tracked[n].state=="watch" and not p.rec[n])
end

-- Your partner and your group (7.6): "breaks partner a.i because they get affected by the mod too" --------
do
    local MATE=id(50)
    local a,p=start()
    replies["PLAYER::_IS_SWITCH_PARTNER_ACTIVE"]=function()return p.duo==true end
    replies["PLAYER::_GET_PARTNER_PED"]=function()return MATE end
    local function wait(seconds)
        for _=1,seconds*20 do
            a.S.now+=0.05 a.S.real+=0.05
            local t=a.S.tracked[MATE]
            if t then a.U.ped(t) end
        end
    end
    local function look() a.Scan.on_h,a.Scan.on_t=MATE,a.S.now a.T.track(MATE,true) end
    p.duo=true
    wait(3)
    look()
    check("Your partner is never watched, not even when you aim at them",not a.S.tracked[MATE] and not p.hp[MATE] and not p.mx[MATE])
    p.duo=false
    wait(6)
    a.T.track(MATE)
    check("With nobody at your side they are like anyone",a.S.tracked[MATE]~=nil and p.mx[MATE]==100200)
    p.duo=true
    wait(4)
    check("Someone who joins you is let go, with their own health",not a.S.tracked[MATE] and p.hp[MATE]==200 and p.mx[MATE]==200)
    wait(6)
    a.T.track(MATE)
    check("And stays left alone",not a.S.tracked[MATE] and p.mx[MATE]==200)
    p.duo,p.ally=false,true
    wait(6)
    a.T.track(MATE)
    check("The people in your group too",not a.S.tracked[MATE] and p.mx[MATE]==200)
    p.duo,p.ally=true,false
    a.cfg.kill_anyone,a.cfg.kill_allies=true,true
    wait(6)
    a.T.track(MATE)
    check("With Kill anyone and Allies too they are still left alone while you don't aim at them",not a.S.tracked[MATE])
    wait(1)
    look()
    check("Aim at them and they count",a.S.tracked[MATE]~=nil)
    wait(8)
    check("Look away without a shot and they are let go again",not a.S.tracked[MATE] and p.mx[MATE]==200)
    wait(1)
    look()
    p.hp[MATE]-=40 p.rec[MATE]=true a.S.shot_t=a.S.now
    wait(10)
    check("Shoot them and they stay in it",a.S.tracked[MATE]~=nil and a.S.tracked[MATE].by_player)
end
do -- what your partner and others shoot
    local a,p,t=start()
    p.hp[h]-=40
    p.run(0.1)
    check("Someone else's bullet does all of its damage",a.S.tracked[h]==t and p.hp[h]-t.buffer==160)
    for _=1,10 do if p.hp[h]>0 then p.hp[h]-=40 p.run(1) end end
    check("And in the end they die of it",p.hp[h]<=0)
end
print(passed,"hit and protection checks passed")
