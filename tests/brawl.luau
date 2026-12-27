-- Takedowns, punches on the ground, people the game keeps on their feet, walking off hurt, and shotguns to the head.
-- The person here falls the way a player's log shows it: tackled, they lie in an animation of the game, as tall as
-- someone standing and no ragdoll; a combat task or a switched-off ragdoll gets them up again.
local function boot()
-- INSERT SCRIPT
    return {S=S,T=T,U=U,N=N,W=W,B=B,F=F,H=H,Fx=Fx,Wp=Wp,Scan=Scan,K=K,M=M,cfg=cfg,defaults=DEFAULTS}
end

local passed=0
local function check(label,ok)
    assert(ok,label)
    passed+=1
    print("PASS",label)
end
local player=string.rep("p",16)
local h=string.format("%016d",1)
local HEAD,PELVIS,CHEST,CALF,THIGH=0x34C53E77,0x8133DE19,0x2B3FA955,0xD1BD2D01,0x3314F242
local FIST,BAT,PISTOL,SHOTGUN,KNIFE=0xA2719263,0x958A4A8F,0x1B06D571,0x1D073A89,0x3DEF9F33

local function start(options,preset)
    data,callbacks,calls,replies={},{},{},{}
    local p={hp=200,mx=200,logs={},x=1.2,pose="stand",till=0,block=0,can=true,task="",combat=false,flee=false,car=false,speed=0,pace=0,
        bone=HEAD,rec=false,fights=0,goes=0,falls=0,cleared=0,drops=0}
    vise.native.available=function()return true end
    vise.log=function(s)table.insert(p.logs,s)end
    local a
    local function low()return p.pose=="rag" end
    local function flat()return p.pose=="rag" or p.pose=="anim" end
    local function up(s)if flat() then p.pose,p.till="up",a.S.now+(s or 0.8) end end
    p.flat=flat
    replies["PLAYER::PLAYER_PED_ID"]=function()return player end
    replies["PED::IS_PED_HUMAN"]=function()return true end
    replies["ENTITY::DOES_ENTITY_EXIST"]=function()return true end
    replies["ENTITY::IS_ENTITY_DEAD"]=function(k)return k==h and p.hp<=0 end
    replies["PED::IS_PED_DEAD_OR_DYING"]=function(k)return k==h and p.hp<=0 end
    replies["ENTITY::GET_ENTITY_COORDS"]=function(k)if k==player then return 0,0,1 end return p.x,0,if low() then 0.2 else 1 end
    replies["ENTITY::GET_ENTITY_FORWARD_VECTOR"]=function(k)return if k==h then -1 else 1,0,0 end
    replies["ENTITY::GET_ENTITY_HEIGHT_ABOVE_GROUND"]=function(k)return if k==h and low() then 0.2 else 1 end
    replies["ENTITY::GET_ENTITY_SPEED"]=function(k)return if k==h then p.speed else p.pace end
    replies["ENTITY::GET_ENTITY_HEALTH"]=function(k)return if k==h then p.hp else 200 end
    replies["ENTITY::GET_ENTITY_MAX_HEALTH"]=function(k)return if k==h then p.mx else 200 end
    replies["ENTITY::SET_ENTITY_HEALTH"]=function(_,n)p.hp=n end
    replies["ENTITY::SET_ENTITY_MAX_HEALTH"]=function(_,n)p.mx=n end
    replies["PED::SET_PED_MAX_HEALTH"]=function(_,n)p.mx=n end
    replies["ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ENTITY"]=function(_,by)return by==player and p.rec==true end
    replies["ENTITY::CLEAR_ENTITY_LAST_DAMAGE_ENTITY"]=function()p.rec=false end
    replies["ENTITY::GET_ENTITY_CAN_BE_DAMAGED"]=function()return true end
    replies["ENTITY::GET_ENTITY_PROOFS"]=function()return 0 end
    replies["PED::GET_PED_RELATIONSHIP_GROUP_HASH"]=function()return 0xF50C2F4A end
    replies["PED::GET_PED_LAST_DAMAGE_BONE"]=function(_,out)buffer.writeu32(out,0,p.bone)return true end
    replies["PED::GET_PED_BONE_COORDS"]=function(k,b)
        if b<0 then b+=4294967296 end
        if k==player then return 0,0,1 end
        if b==HEAD then return if flat() then p.x+0.55 else p.x,0,if flat() then 0.2 elseif p.crouch then 0.9 else 1.65 end
        return p.x,0,if flat() then 0.15 elseif p.crouch then 0.5 else 1
    end
    replies["PED::IS_PED_RAGDOLL"]=function(k)return k==h and low() end
    replies["TASK::IS_PED_GETTING_UP"]=function(k)return k==h and p.pose=="up" end
    replies["PED::IS_PED_FLEEING"]=function(k)return k==h and p.flee end
    replies["PED::IS_PED_IN_COMBAT"]=function(k)return k==h and p.combat end
    replies["PED::IS_PED_IN_ANY_VEHICLE"]=function(k)return k==h and p.car end
    replies["PED::IS_PED_IN_MELEE_COMBAT"]=function(k)return k==player and a.S.weapon_cls=="fist" end
    replies["PED::GET_PED_IS_GRAPPLING"]=function(k)return k==player and p.held==true end
    replies["PED::GET_PED_IS_BEING_GRAPPLED"]=function(k)return k==h and p.held==true end
    replies["PED::IS_PED_PERFORMING_MELEE_ACTION"]=function(k)return k==player and p.swing==true end
    replies["PED::IS_PED_BEING_STEALTH_KILLED"]=function(k)return k==h and p.stealth==true end
    replies["PED::WAS_PED_KNOCKED_OUT"]=function(k)return k==h and p.out==true end
    replies["PED::SET_PED_CAN_RAGDOLL"]=function(_,on)p.can=on if not on then up(0.3) end end
    replies["PED::_REQUEST_RAGDOLL_FOR_PED"]=function(_,req)
        p.falls+=1
        p.kind=buffer.readu32(req,0)
        if p.can and not p.stiff and not p.car then p.pose,p.till="rag",a.S.now+buffer.readi32(req,4)/1000 end
        return true
    end
    replies["PED::_BLOCK_PED_GETUP_FOR_TIME"]=function(_,ms)p.block=math.max(p.block,a.S.now+ms/1000)end
    replies["PED::_UNBLOCK_PED_GETUP"]=function()p.block=0 end
    local function task(name,run)
        return function()
            if name=="fight" then p.fights+=1 elseif name=="go" then p.goes+=1 end
            p.task,p.combat,p.speed=name,name=="fight",run
            if p.pose=="anim" then up() end -- a new order ends the animation
        end
    end
    replies["TASK::TASK_COMBAT_PED"]=task("fight",0.5)
    replies["TASK::TASK_GO_TO_COORD_ANY_MEANS"]=task("go",1.3)
    replies["TASK::TASK_WANDER_STANDARD"]=task("go",1.3)
    replies["TASK::TASK_HANDS_UP"]=task("hands",0)
    replies["TASK::TASK_STAND_STILL"]=task("stand",0)
    replies["TASK::CLEAR_PED_TASKS"]=function()p.task,p.combat="",false end
    replies["TASK::CLEAR_PED_TASKS_IMMEDIATELY"]=function()p.cleared+=1 p.task,p.combat="",false if p.frees then p.stiff=false end end
    a=boot()
    if preset then a.M.load_preset(preset) end
    a.cfg.enabled,a.cfg.log_hits,a.cfg.tough_on=true,true,true -- with the hidden health, as in the game
    a.cfg.game_down=0 -- the game's own disabled state has its own tests
    -- luck off: every person here is the same
    a.cfg.sucker_chance,a.cfg.ko_lucky,a.cfg.give_up,a.cfg.rocked_chance,a.cfg.knockdown_chance,a.cfg.daze_chance,a.cfg.escalate,a.cfg.punch_disarm=0,0,0,0,0,0,0,0
    a.cfg.punch_feel,a.cfg.fight_types,a.cfg.ko_delay,a.cfg.ko_fist_min,a.cfg.ko_fist_max,a.cfg.aftermath=false,false,0,12,12,0
    a.cfg.panic_on,a.cfg.buckle_on,a.cfg.hit_flinch_chance,a.cfg.beg_chance,a.cfg.mount_fatal=false,false,0,0,0
    for k,v in options or {} do a.cfg[k]=v end
    local s=a.S
    s.now,s.real,s.player,s.weapon_cls,s.weapon=10,10,player,"fist",FIST
    s.shot_t,s.melee_t,s.px,s.py,s.pz=-10,-10,0,0,1
    a.T.track(h)
    local t=assert(s.tracked[h])
    function p.step()
        s.now+=0.04 s.real+=0.04 s.dtw=0.04 t.dtw=0.04
        if p.falling and s.now>=p.falling then
            p.falling=nil
            if p.can and p.task~="new" then p.pose,p.till="anim",s.now+1.6 end
        end
        if flat() and s.now>=p.till and s.now>=p.block and not p.stay then up() end
        if p.pose=="up" and s.now>=p.till then p.pose="stand" end
        if p.ticks and p.pose=="anim" and not p.rec then -- lying on them: a point each time, and the game doesn't name you
            p.hp-=1 p.bone=CALF
            if not p.idle then s.melee_t=s.now end
        end
        if p.speed>0 and p.pose=="stand" and p.moves then p.x+=p.speed*0.04 end
        if s.tracked[h]==t then a.U.ped(t) end
    end
    function p.run(seconds,stop)
        for _=1,math.floor(seconds/0.04+0.5) do
            p.step()
            if s.tracked[h]~=t or (stop and stop()) then return true end
        end
        return false
    end
    function p.hit(damage,bone,cls)
        s.weapon_cls=cls or "fist"
        s.weapon=if s.weapon_cls=="fist" then FIST elseif s.weapon_cls=="blunt" then BAT elseif s.weapon_cls=="blade" then KNIFE else PISTOL
        s.gun=if s.weapon_cls=="gun" then 1 else nil
        if s.weapon_cls=="gun" then s.shot_t=s.now else s.melee_t=s.now end
        p.bone,p.rec=bone or HEAD,true
        p.hp-=damage
        p.step()
        p.rec=false
    end
    -- a tackle: the blow to the leg, and they lie there half a second later, unless something keeps them up
    function p.tackle()p.falling=s.now+0.5 p.hit(40,CALF) end
    function p.said(text)return string.find(table.concat(p.logs,"\n"),text,1,true)~=nil end
    p.run(0.6)
    return a,p,t
end

-- Your tackle ------------------------------------------------------------------------------------------
do
    local a,p,t=start()
    t.fought_back,p.combat=true,true -- they're fighting you already
    for _=1,3 do p.hit(18) p.run(0.7) end
    check("Punches keep them on their feet",t.rag_lock and p.can==false and p.pose=="stand")
    local points=t.ko_frac
    p.ticks=true
    p.tackle()
    check("A tackle may bring them down again",not t.rag_lock and p.can and t.ko_frac==points)
    p.run(0.6)
    check("They lie there: no ragdoll, and as tall as someone standing",p.pose=="anim" and a.T.on_ground(t) and not a.T.upright(t))
    local fights,hp,hits=p.fights,p.hp,t.punches
    p.run(1.5)
    check("Nobody tells them to fight on while they lie there",p.fights==fights and p.pose=="anim")
    check("Lying on them doesn't count as punches, and costs them nothing",t.punches==hits and p.hp>=hp and t.ko_frac==points)
    p.idle=true
    p.run(1.2)
    check("Not while you do nothing either",t.punches==hits and p.hp>=hp-1 and t.ko_frac==points)
    p.idle=false
    p.hit(200)
    check("The first blow on the ground lands, and counts once",p.flat() and t.punches==hits+1 and math.abs(t.ko_frac-points-1/t.need_fist)<1e-6 and t.state=="watch")
    local n=1
    for _=1,3 do p.run(1.4) if p.flat() then p.hit(200) n+=1 end end
    check("And the next ones ("..n..")",n==4 and t.state=="watch" and not t.rag_lock)
    local t0=a.S.now
    p.ticks=false
    p.run(12,function()return p.pose=="stand" end)
    check(string.format("Then they get up by themselves (%.1f s later)",a.S.now-t0),p.pose=="stand" and a.S.now-t0<6 and t.pin==nil)
    p.run(1.5)
    check("Still at it: nobody has to tell them",p.combat and p.fights==fights)
    p.combat=false
    p.run(1.5)
    check("If the game lets it go, they come for you again",p.combat and p.fights>fights)
    check("The log says how long you had",p.said("on the ground: ") and p.said("4 hits"))
end
do
    local a,p,t=start()
    p.tackle()
    p.run(0.6)
    local t0=a.S.now
    p.run(12,function()return p.pose=="stand" end)
    local s=a.S.now-t0
    check(string.format("Left alone, they're up again after some seconds (%.1f)",s),s>3.5 and s<6.5)
    p.run(1)
    p.tackle() p.run(0.9)
    check("Every takedown counts anew",t.pin~=nil and p.flat())
    -- hitting on and on
    t.need_fist=1000
    t0=a.S.now
    while a.S.now-t0<20 and p.flat() do p.run(0.7) if p.flat() then p.hit(90,CHEST) end end
    check(string.format("Nobody is held down for good (%.1f s)",a.S.now-t0),a.S.now-t0>8)
end
do
    local a,p,t=start()
    p.tackle() p.run(1)
    p.x=5
    p.run(1.6)
    check("Walk away and they get up",t.pin==nil and p.pose~="anim" and p.said("you walked away"))
    a,p,t=start()
    p.tackle() p.run(1)
    a.S.weapon_cls,a.S.weapon,a.S.gun="gun",PISTOL,1
    p.run(1.6)
    check("Draw a gun and they do, too",t.pin==nil and p.said("you stopped fighting"))
    a,p,t=start({ground_fight=false})
    p.tackle() p.run(0.9)
    check("Ground fight off: the game decides how long they stay down",t.pin==nil)
    a,p,t=start({fight_on=false})
    p.tackle() p.run(0.9)
    check("Better fist fights off: the same",t.pin==nil)
    a,p,t=start()
    p.hit(18)
    check("One punch locks them on their feet",t.rag_lock)
    p.pace=5
    p.run(0.1)
    check("Run at them and they can fall: that may be a tackle",not t.rag_lock and p.can)
end
do -- a takedown from a hold, and one while they're rocked or dazed
    local a,p,t=start()
    p.held=true p.run(0.5)
    p.pose,p.till,p.held="anim",a.S.now+1.6,false
    p.run(1)
    check("Thrown to the ground: the same few seconds",t.pin~=nil and p.flat())
    for _,st in {"rocked","daze"} do
        a,p,t=start()
        p.hit(18)
        if st=="rocked" then a.F.start_rocked(t,false) else a.W.start_daze(t,"fist") end
        p.run(0.4)
        p.tackle()
        t.end_t=a.S.now+1
        p.run(2.5)
        check("Taken down while "..st..": they stay down, too",p.flat() and t.pin~=nil and t.state==st)
        local points=t.ko_frac
        p.hit(200)
        check("Blows count there as well",t.state==st and t.ko_frac>points and t.ko_frac<points+0.2)
        p.run(12,function()return t.pin==nil end)
        p.run(6)
        check("And it ends",t.pin==nil and t.state=="watch" or st=="daze")
    end
end
do -- how a fight ends on the ground
    local a,p,t=start()
    p.tackle() p.run(0.9)
    t.ko_frac=0.95
    p.hit(200)
    check("The last blow it takes knocks them out",t.state=="ko" and not t.ko_dies and p.hp>0 and p.said("out for"))
    a,p,t=start()
    p.tackle() p.run(0.9)
    p.hit(66700)
    check("The game's own knockout in one blow is a hard punch, not the end",t.state=="watch" and t.ko_frac<0.2 and p.hp>0)
    a,p,t=start()
    p.tackle() p.run(0.9)
    t.ko_frac=0.9
    p.hit(66700)
    check("Nearly out, it is the end, and they live",t.state=="ko" and not t.ko_dies and p.hp>0)
    a,p,t=start({ko_on=false})
    p.tackle() p.run(0.9)
    local n=0
    while n<60 and t.state=="watch" and a.S.tracked[h]==t do n+=1 p.hit(200) p.run(0.5) end
    p.run(60)
    check("Without knockouts a beating kills in the end ("..n..")",n<40 and p.hp<=0)
    a,p,t=start()
    p.pose,p.till="rag",a.S.now+4 t.last_punch=a.S.now
    p.run(0.3)
    p.hit(120,HEAD,"blunt")
    check("A bat on the ground still counts as a bat",t.state=="watch" and math.abs(t.ko_frac-1/t.need_bat)<1e-6)
end
do
    local a,p,t=start()
    p.hit(85,THIGH)
    check("A kick in the leg is a kick: it hurts, and they may fall",t.punches==1 and not t.rag_lock and p.can and t.tackle_t==nil)
    a,p,t=start({ko_fist_min=10,ko_fist_max=10})
    for _=1,40 do if t.state~="watch" then break end p.hit(18) p.run(0.6) end
    check("Punches alone end it at the number in the menu ("..t.punches..")",t.state=="ko" and t.punches>=10 and t.punches<=11)
    a,p,t=start({ko_fist_min=30,ko_fist_max=30})
    for _=1,60 do if t.state~="watch" then break end p.hit(80) p.run(0.6) end
    check("And not sooner because their health ran out ("..t.punches..")",t.state=="ko" and t.punches>=30 and t.punches<=31)
end

-- Asked to go down, and still up --------------------------------------------------------------------------
do
    local a,p,t=start()
    p.stiff,p.pose,p.stay=true,"anim",true -- they lie there in an animation the game won't give up
    a.W.start_downed(t,"crit")
    t.end_t=a.S.now+60
    p.run(8)
    check("Lying in the game's own animation is down: nobody staggers off",t.state=="downed" and not p.said("couldn't be held down"))
    a,p,t=start()
    p.car=true
    a.W.start_downed(t,"drop") t.fatal=false
    p.run(1)
    check("In a car nobody falls down: hurt, and they drive on",t.state=="watch" and p.goes==0 and p.hp>0 and p.said("hurt in the car"))
    a,p,t=start()
    p.car=true
    a.W.start_ko(t,"head","test",true)
    p.run(1)
    check("Or it kills them there",p.hp<=0)
    a,p,t=start()
    p.stiff,p.frees=true,true
    a.W.start_downed(t,"crit")
    t.end_t=a.S.now+60
    p.run(1.5)
    check("Something else has them: that ends, and down they go",p.cleared==1 and p.pose=="rag" and t.state=="downed" and p.said("won't go down"))
    a,p,t=start()
    p.stiff=true
    a.W.start_downed(t,"crit")
    t.end_t,t.fatal=a.S.now+60,false
    local t0=a.S.now
    p.run(5,function()return t.state~="downed" end)
    check(string.format("If nothing helps, the mod gives up sooner (%.1f s)",a.S.now-t0),t.state=="watch" and a.S.now-t0<2.6 and p.cleared==1)
    check("And they leave hurt",(t.sore or 0)>=2 and p.task=="go")
end

-- Walking off --------------------------------------------------------------------------------------------
do
    local a,p,t=start({fight_back=0})
    p.hit(18)
    a.F.start_rocked(t,false)
    p.run(12,function()return t.state=="watch" end)
    check("Rocked and never fought back: they leave, and look hurt",p.task=="go" and (t.sore or 0)>=2 and t.sore_head)
    a,p,t=start()
    p.hit(18) p.combat=true
    a.F.start_rocked(t,false)
    p.run(12,function()return t.state=="watch" end)
    check("Someone who was fighting you goes on with it",p.task=="fight")
    a,p,t=start({buckle_on=true})
    p.hit(30,CHEST,"gun") p.combat=true
    a.W.start_buckle(t,{bone=CHEST})
    t.end_t=a.S.now+1
    for _=1,40 do p.run(0.3) if t.state=="watch" then break end end
    check("Also after the knees buckled",t.state~="watch" or p.task=="fight")
    a,p,t=start()
    a.N.hands_up(h,player,3000)
    p.run(2.9)
    check("Begging takes the time it takes",p.task=="hands" and p.goes==0)
    p.run(0.3)
    check("Then they leave, hurt",p.task=="go" and (t.sore or 0)>=2)
    for _=1,12 do
        a,p,t=start()
        p.hit(18)
        t.ko_frac=0.7
        a.F.quit(t)
        p.run(11)
        check("Given up: hurt, not strolling",p.task=="go" and (t.sore or 0)>=2 and t.sore_head)
    end
    a,p,t=start({hurt_s=0})
    a.F.quit(t) p.run(11)
    check("With Stay hurt off they just leave",p.task=="go" and (t.sore or 0)==0)
end
do -- the game lets someone you shot walk on
    local function shot(options)
        local a,p,t=start(options)
        p.x=10
        p.hit(30,CHEST,"gun")
        p.task,p.combat,p.speed,p.goes,p.fights="game",false,1.2,0,0
        return a,p,t
    end
    local a,p,t=shot({fight_back=0})
    check("Shot, and still in the mod's watch",t.state=="watch" and t.wounds>0)
    p.run(6)
    check("Strolling on: they turn away and leave, hurt",p.task=="go" and p.goes>=1 and (t.sore or 0)>=2 and p.said("walked on as if nothing happened"))
    local n=#p.logs
    p.speed=1.2
    p.run(10)
    check("Told once: from then on they are on their way",not string.find(table.concat(p.logs,"\n",n+1),"as if nothing happened",1,true))
    a,p,t=shot({fight_back=1}) t.brave=1
    p.run(6)
    check("Or they come for you",p.task=="fight")
    for name,set in {["Fleeing"]=function(p)p.flee=true end,["Fighting"]=function(p)p.combat=true end,["Running"]=function(p)p.speed=4 end,
        ["Cowering"]=function(p)p.speed,p.crouch=0,true end,["In a car"]=function(p)p.car=true end} do
        a,p,t=shot({fight_back=0})
        set(p)
        p.run(12)
        check(name.." is an answer: left alone",not p.said("as if nothing happened") and p.fights==0)
    end
    a,p,t=shot({fight_back=0})
    p.speed=0
    p.run(6)
    check("Just standing there isn't",p.goes>=1 and p.said("walked on as if nothing happened (0.0 m/s"))
    a,p,t=shot({fight_back=0})
    for _=1,25 do p.run(4) p.task,p.speed,t.sore="game",1.2,0 end
    local _,times=string.gsub(table.concat(p.logs,"\n"),"as if nothing happened","")
    check("It doesn't go on for ever ("..times..")",times>=1 and times<=4)
    a,p,t=start({fight_back=0})
    p.task,p.speed="game",1.2
    p.run(20)
    check("Nobody else is told anything",p.goes==0 and p.fights==0)
end

-- A shotgun: where you aim, and how close ------------------------------------------------------------------
do
    local function blast(aim,distance,damage,gun,bone,recoil,lying,options)
        local a,p,t=start(options or {survive_chance=1})
        p.x=distance
        if lying then p.pose,p.till="rag",a.S.now+30 end
        local s=a.S
        s.weapon_cls,s.weapon,s.gun="gun",if gun==4 then SHOTGUN else PISTOL,gun
        local function look(z)local n=math.sqrt(distance^2+(z-1.7)^2) a.Scan.aimed(0,0,1.7,distance/n,0,(z-1.7)/n) end
        for _=1,4 do look(aim) p.step() end
        s.now+=0.04
        s.shot_t=s.now
        look(aim+(recoil or 0)) -- the view is up already
        p.bone,p.rec=bone or THIGH,true
        p.hp-=damage
        a.U.ped(t)
        return p.said("gun head") or p.said("gun neck"),a.S.tracked[h]~=t,p,a,t
    end
    local head,dead,p=blast(1.7,6,80,4)
    check("Aimed at the head, pellets in the leg: a shot to the head, and it kills",head and dead and p.said("aimed at the head"))
    check("The kick of the gun doesn't matter",(blast(1.7,6,80,4,nil,0.5)))
    check("From the hip at the chest it stays a shot to the body",not blast(1.2,6,80,4) and not blast(1.2,6,80,4,nil,0.5))
    check("A few pellets from afar are no shot to the head",not blast(1.7,6,20,4) and not blast(1.7,25,80,4))
    check("Other guns: the game says where it hit",not blast(1.7,6,80,1))

    -- the game calls half of a shotgun's hits a leg
    local calm={survive_chance=1,downed_finish=0,spine_on=false,artery_chance=0,heart_chance=0}
    local headed,_,down=blast(0.15,6,80,4,nil,nil,true,calm)
    check("On the ground, aimed at the body and called a leg: the body",not headed and down.said("aimed at the body, not the leg")
        and down.said("gun belly"))
    check("From further off too, with the head behind it",not blast(0.15,12,80,4,nil,nil,true,calm))
    local _,_,feet=blast(-0.9,6,80,4,nil,nil,false,calm)
    check("Aimed at the feet it's a leg",feet.said("gun leg") and not feet.said("aimed at"))
    local function left(aim)
        local _,_,p,_,t=blast(aim,6,80,4,nil,nil,false,calm)
        for _,line in p.logs do
            local n=string.match(line,"gun leg, damage %d+ %(game 80%), health left (%d+)")
            if n then return tonumber(n),t.state,t.kind end
        end
        return 0,t.state,t.kind
    end
    local body,state,kind=left(1.1)
    local leg=left(-0.9)
    check("Standing they go down with the leg, and take what the body takes",body<leg-5 and state=="downed" and kind=="leg")
    local _,_,_,a,t=blast(0.15,6,80,4,nil,nil,true,calm)
    local function ends(raw,gun,p)
        t.pellets=if raw then {raw=raw,wm=a.Wp.mult(gun)} else nil
        local n=0
        for _=1,200 do t.gs=0 if a.W.body_ends(t,p) then n+=1 end end
        return n/200
    end
    check("On the ground a blast from close by kills sooner than one from further off",ends(200,4,0.3)>ends(60,4,0.3)+0.2)
    check("And every other gun as before",math.abs(ends(nil,1,0.3)-0.3)<0.12)
    local _,_,late=blast(0.15,6,80,1,nil,nil,true,calm)
    check("A pistol's shot to the leg stays one",late.said("gun leg") and not late.said("aimed at"))
end
-- Getting up: they finish it ----------------------------------------------------------------------------
-- on their way up: the pose of someone halfway, no longer flat
local function rise(a,p,s)p.pose,p.till="up",a.S.now+(s or 2.3) end
local function rag(p,a,s)p.pose,p.till="rag",a.S.now+s end
do
    local a,p,t=start({ko_fist_min=3,ko_fist_max=3})
    for _=1,2 do p.hit(12) p.run(0.4) end
    rise(a,p)
    p.run(0.3)
    local falls=p.falls
    p.hit(12)
    check("Knocked out on the way up: it waits",t.state=="watch" and t.due~=nil and p.falls==falls and p.pose=="up")
    p.run(2.1)
    check("They get to their feet first",p.pose=="stand" and t.state=="watch" and p.falls==falls)
    p.run(1.1,function()return t.state=="ko" end)
    check("They sway for a moment, and then they go down",t.state=="ko" and p.pose=="rag" and t.due==nil)
end
do
    local a,p,t=start({ko_fist_min=3,ko_fist_max=3})
    for _=1,2 do p.hit(12) p.run(0.4) end
    rise(a,p,1)
    p.hit(12)
    p.run(1.05)
    assert(p.pose=="stand" and t.due and t.state=="watch")
    p.hit(12)
    check("One more punch once they stand, and they're out at once",t.state=="ko" and t.due==nil)
    a,p,t=start({ko_fist_min=3,ko_fist_max=3})
    for _=1,2 do p.hit(12) p.run(0.4) end
    rise(a,p,60)
    p.hit(12)
    p.run(3.7)
    assert(t.state=="watch" and t.due)
    p.run(0.6)
    check("Someone who never gets up isn't waited for longer than four seconds",t.state=="ko" and t.due==nil)
    a,p,t=start({ko_fist_min=3,ko_fist_max=3})
    for _=1,2 do p.hit(12) p.run(0.4) end
    rag(p,a,3)
    p.run(0.2)
    p.hit(12)
    check("Flat on the ground they're out at once, as before",t.state=="ko")
end
do
    local a,p,t=start({ko_fist_min=30,ko_fist_max=30,knockdown_chance=1,rocked_chance=1,punch_feel=true})
    a.cfg.fight_types=true
    rise(a,p)
    local falls,blocks=p.falls,p.block
    for i=1,5 do p.hit(12,if i%2==0 then CHEST else HEAD) p.run(0.2) end
    check("Punches on the way up count",t.punches==5 and t.ko_frac>0.05 and p.said("hit (watch)"))
    check("But none of them stops it",p.falls==falls and p.pose=="up" and t.state=="watch" and t.fx=="" and p.block==blocks)
    p.run(1.4)
    check("So they stand when they should",p.pose=="stand")
    p.hit(12)
    p.run(0.5)
    p.hit(12)
    check("For the next few seconds a punch neither rocks them nor knocks them over",p.pose=="stand" and t.state=="watch" and p.falls==falls)
    for _=1,6 do p.hit(12) p.run(0.9,function()return t.state~="watch" or p.pose~="stand" end) end
    check("After that it can again",t.state=="rocked" or p.falls>falls)
end
do
    local a,p,t=start({daze_fall=1,ko_fist_min=30,ko_fist_max=30})
    p.hit(12)
    rag(p,a,2)
    p.run(0.3)
    a.W.start_daze(t,"wake")
    t.next_fall,t.next_lurch=a.S.now,a.S.now+99 -- (a wobble would count as a fall here)
    p.run(8,function()return p.pose=="stand" end)
    local falls,t0=p.falls,a.S.now
    p.run(5.8)
    check("Concussed people stay up for six seconds or more once they're on their feet",p.falls==falls and p.pose=="stand" and t.state=="daze")
    p.run(12,function()return p.falls>falls end)
    check("Then their legs can give way again",p.falls>falls and a.S.now-t0<14)
    local down=a.S.now
    p.run(9,function()return p.pose=="stand" end)
    check("And they lie there for more than a second",a.S.now-down>1.4)
end
do
    local a,p,t=start({daze_fall=1,ko_fist_min=60,ko_fist_max=60})
    p.combat,t.fought_back=true,true
    a.W.start_daze(t,"fist")
    t.end_t,t.ko_frac=a.S.now+1,0.95
    local falls=p.falls
    for _=1,20 do
        t.last_punch,t.next_lurch=a.S.now,a.S.now+99 -- (blows that don't knock anyone over)
        p.run(0.8)
    end
    check("In the middle of a fight nobody passes out by themselves",t.state=="daze" and p.falls==falls)
    p.run(12,function()return t.state~="daze" or p.falls>falls end)
    check("After it they can",t.state~="daze" or p.falls>falls)
end
do
    for _,st in {"rocked","daze","buckle","stun","head"} do
        local a,p,t=start({daze_fall=0,stamina_on=false})
        if st=="rocked" then a.F.start_rocked(t,true) elseif st=="daze" then a.W.start_daze(t,"wake") t.fatal=true
        elseif st=="buckle" then a.W.start_buckle(t,{bone=CHEST}) t.phase="stagger" elseif st=="stun" then a.W.start_stun(t,{zone="belly"})
        else a.W.start_head(t,HEAD,"shot") t.fatal=true end
        p.run(0.2)
        assert(t.state==st,st..": "..t.state)
        rise(a,p)
        p.run(0.2)
        t.end_t,t.next_lurch=a.S.now,a.S.now+99
        local falls=p.falls
        p.run(2)
        check("Time's up while they're getting up ("..st.."): it waits",t.state==st and p.falls==falls and p.pose=="up")
        check("And goes on once they've stood for a moment ("..st..")",p.run(5,function()return t.state~=st end))
    end
end
do
    local a,p,t=start({hs_ups_min=3,hs_ups_max=3,hs_out_min_s=1,hs_out_max_s=1,head_min_s=6,head_max_s=6,head_stumble=false})
    a.W.start_fade(t)
    p.run(12,function()return t.phase=="walk" end)
    assert(t.phase=="walk")
    local t0=a.S.now
    p.run(3.8)
    check("A few steps at least with a head wound",t.phase=="walk")
    rise(a,p)
    local falls=p.falls
    p.run(2)
    check("Nor do they pass out in the middle of getting up",t.phase=="walk" and p.falls==falls and p.pose=="up")
    p.run(6,function()return t.phase~="walk" end)
    check("They do it on their feet",t.phase=="lie" and p.falls>falls)
end
do
    local a,p,t=start()
    p.hit(12)
    rise(a,p)
    p.run(0.1)
    local falls=p.falls
    check("Nothing but a bullet makes someone fall who's on the way up",not a.N.ragdoll(h,a.K.RELAX,500,900) and p.falls==falls)
    a.W.fall(t,900,5)
    check("And no push stays behind",#a.S.pushes==0 and p.falls==falls)
    a.S.shot_t=a.S.now
    check("A bullet does",a.N.ragdoll(h,a.K.RELAX,500,900) and p.falls==falls+1)
end
do
    local n=0
    for i=1,40 do
        local a,p,t=start({aftermath=1,daze_on=false})
        a.S.now+=i
        a.F.aftermath(t,"after the fight")
        if t.state=="downed" then n+=1 end
    end
    check("After a fight nobody on their feet just lies down",n==0)
end

-- Knives and holds ----------------------------------------------------------------------------------------
local calm={body_drop_chance=0,look_hand_chance=0,spine_on=false,wound_on=false,disarm_chance=0,hit_flinch=true,hit_flinch_chance=1}
local function with(more)
    local o=table.clone(calm)
    for k,v in more or {} do o[k]=v end
    return o
end
do
    local a,p,t=start(with({body_drop_chance=1}))
    p.hit(45,CHEST,"blade")
    check("A stab bleeds at once, and nothing cuts your arm short",t.wounds==1 and t.stab~=nil and p.pose=="stand" and p.falls==0
        and t.state=="watch")
    p.run(0.4)
    p.hit(20,CHEST,"blade")
    p.run(0.4)
    check("Another one, and it still waits",t.wounds==2 and t.stab.n==2 and p.falls==0 and p.pose=="stand")
    p.run(0.3)
    check("Your arm is back: now they go down",t.stab==nil and t.state=="downed" and p.pose=="rag" and t.wounds==2)
    check("The log says so",p.said("knife: 2 stabs, wounded after"))
end
do
    local a,p,t=start(calm)
    p.hit(45,CHEST,"blade")
    p.run(3)
    check("A stab they live through doesn't throw them off their feet",p.falls==0 and p.pose=="stand" and t.state=="watch" and t.stab==nil)
    p.hit(30,CHEST,"gun")
    check("A bullet makes them flinch as before",p.falls==1)
    a,p,t=start(calm)
    p.hit(45,CHEST,"blade")
    local s=t.stab
    p.hit(30,CHEST,"gun")
    check("And shows at once, stab or no stab",s~=nil and t.stab==nil and p.falls==1)
end
do
    local a,p,t=start(with({survive_chance=1}))
    local n,t0=0,nil
    for _=1,12 do
        if t.state=="watch" then
            n+=1
            p.hit(45,CHEST,"blade")
            if t0==nil and a.T.real(t)<=0 then t0=a.S.now end
            p.run(0.36)
        end
    end
    check("Stabbed on and on: a deadly stab shows soon, whatever you do ("..n.." stabs)",t0 and t.state=="downed" and t.kind=="crit"
        and a.S.now-t0<1.5 and n<=9)
end
do
    local a,p,t=start(calm)
    p.held=true
    p.run(0.2)
    p.hit(8,CHEST,"blade")
    p.hit(61,CHEST,"blade")
    check("Stabbed in a hold and alive: you stay together",t.stab==nil and p.falls==0 and p.pose=="stand" and t.wounds==2)
    for _=1,2 do p.run(0.5) p.hit(130,CHEST,"blade") end
    assert(a.T.real(t)<=0)
    p.run(2)
    check("Stabbed to death in a hold: nothing cuts the game's animation off",t.stab~=nil and p.falls==0 and p.pose=="stand" and p.hp>0
        and p.cleared==0)
    p.held=false
    p.run(0.7)
    check("You let go, and down they go",p.falls>0 and p.pose=="rag")
    a,p,t=start(calm)
    p.held=true
    p.run(0.2)
    p.hit(300,CHEST,"blade")
    p.run(3.7)
    assert(p.hp>0)
    check("Nobody lives on in your arms for good",p.run(0.6) and p.hp<=0 and p.said("collapse: stabbed to death"))
end
-- a takedown with the knife, as the log has it: their health cut to a third, no bone, and the game doesn't name you
local function takedown(a,p,cls)
    a.S.weapon_cls,a.S.weapon,a.S.gun=cls or "blade",KNIFE,nil
    a.S.melee_t,a.S.shot_t=-10,-10
    p.rec,p.bone,p.hp=false,0,math.floor(p.mx/3)
    p.step()
end
do
    local a,p,t=start(calm)
    p.stealth=true
    takedown(a,p)
    check("Your takedown is yours, also when the game doesn't say so",t.stab~=nil and t.stab.hit.cls=="blade" and t.by_player
        and t.state=="watch" and p.falls==0)
    p.run(2.5)
    check("The game finishes its animation",p.hp>0 and p.falls==0 and p.cleared==0)
    p.stealth=false
    check("And then they're dead, not wounded",p.run(1.6) and p.hp<=0 and p.said("a takedown") and not p.said("will live"))
    a,p,t=start(calm)
    takedown(a,p)
    p.run(1.3)
    assert(p.hp>0)
    check("Without a word from the game it gets a second and a half",p.run(0.5) and p.hp<=0)
    a,p,t=start(calm)
    p.swing=true
    takedown(a,p)
    p.run(2.6)
    check("Or as long as you're at it",p.hp>0 and p.falls==0)
    p.swing=false
    check("Then it's over",p.run(0.2) and p.hp<=0)
    a,p,t=start(calm)
    p.swing=true
    takedown(a,p)
    check("But not for good",p.run(4.2) and p.hp<=0)
    a,p,t=start(calm)
    p.stealth,p.out=true,true
    takedown(a,p)
    p.run(1)
    p.stealth=false
    p.run(2)
    check("Choked out with the knife in your hand: out cold, not dead",t.state=="ko" and p.hp>0)
    a,p,t=start(calm)
    a.S.weapon_cls,a.S.weapon,a.S.gun="gun",PISTOL,1
    p.rec,p.bone,p.hp=false,0,math.floor(p.mx/3)
    p.step()
    check("Someone else's critical hit isn't your takedown",t.stab==nil and not t.by_player)
end
do
    local a,p,t=start(calm)
    p.hit(12)
    p.pose,p.till="rag",a.S.now+4
    p.run(0.2)
    local punches=t.punches
    p.hit(45,CALF,"blade")
    p.run(0.8)
    check("Stabbed on the ground it's a wound, not a punch",t.punches==punches and t.fx=="" and t.state=="downed" and t.stab==nil)
    local total,most=0,0
    for i=1,30 do
        a,p,t=start(with({downed_finish=0.15,downed_limb_survive=true,crawl_on=false}))
        for _=1,i*3 do math.random() a.W.body_ends({gs=0},0.5) end
        a.W.start_downed(t,"drop",CHEST,false,false,60)
        p.run(1)
        local n=0
        while p.hp>0 and n<20 do n+=1 p.hit(12,CALF,"blade") p.run(0.6) end
        total+=n most=math.max(most,n)
    end
    check(string.format("On the ground a knife ends it soon (%.1f stabs, %d at most)",total/30,most),total/30<2.8 and most<=6)
end
do
    local a,p,t=start()
    p.hit(12)
    p.held=true
    p.run(0.2)
    local falls=p.falls
    a.W.start_downed(t,"beaten",nil,false,false,12)
    p.run(3)
    check("Someone who's to lie down isn't torn out of your arms",p.falls==falls and p.cleared==0 and p.pose=="stand" and t.state=="downed")
    check("Nor do they walk away from it",not p.said("couldn't be held down") and not p.said("won't go down"))
    p.held=false
    p.run(0.5)
    check("They lie down when you let go",t.state=="downed" and p.pose=="rag")
end
do
    local a,p,t=start()
    p.hit(12)
    p.held=true
    p.run(0.3)
    p.out=true
    p.run(1.5)
    check("Choked out by the game: it lays them down itself",t.state=="watch" and t.due~=nil and p.falls==0 and p.cleared==0)
    p.held=false
    p.pose,p.till="anim",a.S.now+9
    p.run(0.2)
    check("Then they're out cold the mod's way",t.state=="ko" and p.pose=="rag" and p.said("the game's knockout too"))
    a,p,t=start({ko_fist_min=2,ko_fist_max=2})
    p.hit(12)
    p.held=true
    p.run(0.3)
    p.hit(12)
    local falls=p.falls
    check("The last blow in a hold is finished, too",t.state=="watch" and t.due~=nil)
    p.run(0.8)
    check("Then they drop",t.state=="ko" and p.falls>falls)
end
do
    local a,p,t=start()
    p.hit(12)
    p.held=true
    p.run(0.2)
    check("In a hold no request to fall gets through",not a.N.ragdoll(h,a.K.RELAX,500,900) and p.falls==0)
    t.state="downed"
    check("Not even for someone who's to lie there",not a.N.ragdoll(h,a.K.RELAX,500,900) and p.falls==0)
    p.pose,p.till="rag",a.S.now+0.5
    check("Unless they hang limp in your arms already",a.N.ragdoll(h,a.K.RELAX,500,900))
    p.pose,p.held="stand",false
    a.S.now+=0.1
    check("And when it's over it can again",a.N.ragdoll(h,a.K.RELAX,500,900) and p.pose=="rag")
end
do
    -- dying while the game holds the two of you
    local a,p,t=start(calm)
    p.held=true
    p.run(0.2)
    p.hit(900,CHEST,"blunt")
    p.run(0.9)
    check("Beaten to death in a hold: the blow is finished first",p.hp>0 and p.falls==0 and p.pose=="stand" and t.last~=nil)
    check("Then they're dead",p.run(0.5) and p.hp<=0 and p.said("killed in a hold"))
    a,p,t=start(calm)
    a.W.start_dying(t,CHEST,"stagger",a.S.now+1)
    p.held=true
    a.S.melee_t=a.S.now
    p.run(0.1)
    local falls=p.falls
    p.run(1.4)
    check("Their time runs out in your arms: you aren't pulled apart",p.hp>0 and p.falls==falls and t.last~=nil)
    p.held=false
    check("They die when you let go",p.run(0.2) and p.hp<=0 and p.said("died in a hold"))
    a,p,t=start(calm)
    p.held=true
    p.run(0.2)
    p.hit(500,HEAD,"gun")
    check("A bullet doesn't wait for that",a.S.tracked[h]~=t and p.hp<=0)
    a,p,t=start(calm)
    p.held=true
    p.run(0.2)
    a.S.weapon_cls,a.S.weapon,a.S.melee_t="fist",FIST,-10
    p.bone,p.rec=CHEST,false
    p.hp-=290
    p.step()
    check("Nor does someone else's (a human shield)",a.S.tracked[h]~=t and p.hp<=0)
    -- out cold once, and awake again: that mustn't open the door for good
    a,p,t=start({ko_min_s=4,ko_max_s=4,wake_chance=1})
    a.W.start_ko(t,"fist","test")
    t.let_go=true
    p.run(0.2)
    t.end_t=a.S.now+0.1
    p.run(6,function()return t.state=="daze" or t.state=="watch" end)
    p.run(0.1)
    check("Awake again: a hold is safe again",t.state~="ko" and not t.let_go)
end
do
    local a,p,t=start()
    local flags={}
    replies["PED::GET_PED_CONFIG_FLAG"]=function(_,id)return flags[id]==true end
    replies["PED::SET_PED_CONFIG_FLAG"]=function(_,id,on)flags[id]=on end
    table.clear(a.T.flag_ok)
    t.flags=nil
    a.T.flag_on(t,"crit") a.T.flag_on(t,"knockout") a.T.flag_on(t,"finisher")
    assert(flags[209] and flags[242] and flags[272])
    a.S.weapon_cls,a.S.weapon="blade",KNIFE
    p.run(0.5)
    check("A knife in your hand: the game's own rules for whoever is near",not flags[209] and not flags[242] and not flags[272])
    a.S.weapon_cls,a.S.weapon="gun",PISTOL
    p.run(0.5)
    check("Put away, the mod's again",flags[209]==true)
end

print(string.format("%d brawl checks passed",passed))
