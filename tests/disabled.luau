-- The game's own disabled state: who goes there, what happens while they're in it, and how it ends. The game is made up
-- here: it takes people, refuses, is late, gives half an answer or counts them as dying.
local function boot()
-- INSERT SCRIPT
    return {S=S,T=T,U=U,N=N,W=W,B=B,F=F,H=H,Rl=Rl,Rx=Rx,Scan=Scan,K=K,M=M,P=P,cfg=cfg,defaults=DEFAULTS,lab=Lab,note=function()return S.note_text end}
end

local passed=0
local function check(label,ok)
    assert(ok,label)
    passed+=1
    print("PASS",label)
end
local player=string.rep("p",16)
local function id(i) return string.format("%016d",i) end
local HEAD,CHEST,LEG=0x34C53E77,0x2B3FA955,0x3314F242
local count=0
local native=vise.native.call
vise.native.call=function(...)count+=1 return native(...) end

-- how: refuse, delay (seconds until it takes), second (only after the other call), mark (only half an answer), dying (counts
-- as dead or dying), dies (drops dead), wakes (up by itself after so long), stays (ignores so many revives), limp (not while
-- they're limp), early (half an answer at once, the rest later), line (where it begins), now (their health drops at once), noclock (the bleed-out time means nothing), you (says it of you, too)
local function start(options,how,n)
    data,callbacks,calls,replies={},{},{},{}
    local w={logs={},people={},order={},you=false}
    local a
    vise.native.available=function()return true end
    vise.log=function(s)table.insert(w.logs,s)end
    local function limp(p)return p.rag>a.S.now or (p.lying and p.block>a.S.now)end
    local function on(p)return p~=nil and p.on==true and p.hp>0 and p.rag<=a.S.now end
    local function low(p)return (limp(p) and a.S.now-p.fell>0.45) or p.on==true or p.hp<=0 end
    local function get(name,f)replies[name]=function(k,...)local p=w.people[k] if p then return f(p,...) end return false end end
    replies["PLAYER::PLAYER_PED_ID"]=function()return player end
    get("PED::IS_PED_HUMAN",function()return true end)
    replies["ENTITY::DOES_ENTITY_EXIST"]=function()return true end
    get("ENTITY::IS_ENTITY_DEAD",function(p)return p.hp<=0 end)
    get("PED::IS_PED_DEAD_OR_DYING",function(p)return p.hp<=0 or (p.how.dying==true and p.on==true) end)
    replies["ENTITY::GET_ENTITY_COORDS"]=function(k)local p=w.people[k] if not p then return 0,0,1 end return p.y,p.x,if low(p) then 0.3 else 1 end
    replies["ENTITY::GET_ENTITY_VELOCITY"]=function()return 0,0,0 end
    replies["ENTITY::GET_ENTITY_SPEED"]=function(k)local p=w.people[k] return if p then p.speed else 0 end
    replies["ENTITY::GET_ENTITY_FORWARD_VECTOR"]=function()return 0,1,0 end
    replies["ENTITY::GET_ENTITY_HEIGHT_ABOVE_GROUND"]=function(k)local p=w.people[k] return if p and low(p) then 0.3 else 1 end
    replies["ENTITY::GET_ENTITY_HEALTH"]=function(k)local p=w.people[k] return if p then p.hp else 200 end
    replies["ENTITY::GET_ENTITY_MAX_HEALTH"]=function(k)local p=w.people[k] return if p then p.mx else 200 end
    get("ENTITY::SET_ENTITY_HEALTH",function(p,v)if p.hp>0 then p.hp=math.min(v,p.mx) end end)
    get("ENTITY::SET_ENTITY_MAX_HEALTH",function(p,v)if not p.fixed then p.mx=v p.hp=math.min(p.hp,v) end end)
    replies["PED::SET_PED_MAX_HEALTH"]=replies["ENTITY::SET_ENTITY_MAX_HEALTH"]
    get("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ENTITY",function(p,by)return by==player and p.rec==true end)
    get("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ANY_VEHICLE",function(p)return p.car==true end)
    get("ENTITY::CLEAR_ENTITY_LAST_DAMAGE_ENTITY",function(p)p.rec=false end)
    get("ENTITY::GET_ENTITY_CAN_BE_DAMAGED",function()return true end)
    replies["ENTITY::GET_ENTITY_PROOFS"]=function()return 0 end
    get("ENTITY::IS_ENTITY_ATTACHED",function(p)return p.carried==true end)
    get("ENTITY::IS_ENTITY_IN_WATER",function(p)return p.water==true end)
    get("PED::IS_PED_IN_ANY_VEHICLE",function(p)return p.inside==true end)
    replies["PED::GET_PED_RELATIONSHIP_GROUP_HASH"]=function()return 0xF50C2F4A end
    replies["PED::_GET_PED_TOTAL_ARMOUR"]=function(k)local p=w.people[k] return if p then p.armour else 0 end
    replies["PED::_GET_PED_ARMOUR_ON_BODY_PART"]=function(k)local p=w.people[k] return if p then p.part else -1 end
    get("PED::GET_PED_LAST_DAMAGE_BONE",function(p,out)buffer.writeu32(out,0,p.bone)return true end)
    replies["PED::GET_PED_BONE_COORDS"]=function(k,b)
        local p=w.people[k]
        if not p then return 0,0,1 end
        if b<0 then b+=4294967296 end
        return p.y,p.x,if low(p) then 0.3 elseif b==HEAD then 1.6 else 1
    end
    get("PED::IS_PED_RAGDOLL",limp)
    get("TASK::IS_PED_GETTING_UP",function(p)return not limp(p) and p.up>a.S.now end)
    get("PED::_REQUEST_RAGDOLL_FOR_PED",function(p,req)
        p.asks+=1
        if on(p) then p.broken+=1 end -- thrown out of the game's animation
        if not limp(p) and not p.lying then p.fell=a.S.now end
        p.rag=a.S.now+buffer.readi32(req,4)/1000 p.lying=true
        return true
    end)
    get("PED::_BLOCK_PED_GETUP_FOR_TIME",function(p,ms)p.block=a.S.now+ms/1000 end)
    get("PED::_UNBLOCK_PED_GETUP",function(p)p.block=0 end)
    get("TASK::CLEAR_PED_TASKS",function(p)if on(p) then p.broken+=1 end end)
    get("TASK::CLEAR_PED_TASKS_IMMEDIATELY",function(p)if on(p) then p.broken+=1 end end)
    get("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS",function(p,v)p.deaf=v end)
    get("PED::GET_PED_CONFIG_FLAG",function(p,i)return p.flags[i]==true end)
    get("PED::SET_PED_CONFIG_FLAG",function(p,i,v)p.flags[i]=v end)
    get("WEAPON::MAKE_PED_DROP_WEAPON",function(p)p.dropped+=1 return string.rep("0",16) end)
    get("AUDIO::PLAY_PAIN",function(p)p.cries+=1 end)
    replies["GRAPHICS::_ADD_BLOOD_POOL_AT_COORDS_WITH_PARAMS"]=function()w.drops+=1 end
    w.drops=0
    -- the state itself
    get("PED::_FORCE_AI_INCAPACITATION",function(p)
        p.forced+=1
        local h=p.how
        if h.refuse or (h.second and p.hurt==0) or (h.limp and limp(p)) then return false end
        if h.dies then p.hp=0 return true end
        if h.now then p.hp=math.min(p.hp,math.floor(p.mx*(h.line or 1/3))) else p.sink=true end
        p.want=p.want or a.S.now+(h.delay or 0.05)
        return true
    end)
    get("PED::APPLY_DAMAGE_TO_PED",function(p,v)p.hurt+=1 p.hp-=v p.rec=true end)
    get("PED::_SET_PED_BLEEDOUT_TIME",function(p,v)p.bleed=v p.clock=if v>0 then p.clock or a.S.now else nil end)
    get("PED::_FAKE_SET_PED_LOCO_INJURED",function(p,v)p.fake=v end)
    get("PED::_IS_INCAPACITATED",function(p)return on(p) and not p.how.mark end)
    get("PED::_IN_DOWNED_MOTION_STATE",function(p)return on(p) and not p.how.mark end)
    get("PED::IS_PED_INCAPACITATED",function(p)return p.on==true or (p.how.early==true and p.want~=nil) end)
    for _,name in {"PED::_IS_INCAPACITATED","PED::_IN_DOWNED_MOTION_STATE","PED::IS_PED_INCAPACITATED"} do
        local f=replies[name]
        replies[name]=function(k)return if k==player then w.you else f(k) end
    end
    get("PED::WAS_PED_KNOCKED_OUT",function(p)return p.cold==true end)
    local function revive(p)
        p.revives+=1
        if p.on and p.revives>(p.how.stays or 0) then p.on=false p.up=a.S.now+1.2 end
        p.want=nil
    end
    get("PED::REVIVE_INJURED_PED",revive)
    get("PED::_REVIVE_DYING_PED",revive)

    a=boot()
    w.a=a
    local c=a.cfg
    c.enabled,c.guard_on,c.tough_on,c.log_hits,c.game_down=true,true,false,true,1
    c.survive_chance,c.crit_fatal,c.crit_min_s,c.crit_max_s,c.spine_on,c.heart_chance=1,1,30,30,false,0
    c.artery_chance,c.neck_artery,c.gun_damage,c.limb_damage,c.pi_body,c.pi_down=0,0,1,1,1,1
    c.fall_on,c.revive_on,c.kill_anyone,c.head_reflex,c.downed_finish,c.leg_live_min_s,c.leg_live_max_s=false,false,false,0,0,20,20
    c.body_drop_chance,c.buckle_on,c.panic_on,c.look_hand_chance,c.hit_flinch_chance=0,false,false,0,0
    for k,v in options or {} do c[k]=v end
    local s=a.S
    s.now,s.real,s.player,s.weapon_cls,s.weapon,s.gun=10,10,player,"gun",0x1B06D571,1
    s.shot_t,s.melee_t,s.px,s.py,s.pz=-10,-10,0,0,1

    function w.step(dt)
        dt=dt or 0.04
        s.now+=dt s.real+=dt s.dtw=dt
        for _,p in w.order do
            local h=p.how
            if p.hp>0 then
                if p.sink then p.sink=nil p.hp=math.min(p.hp,math.floor(p.mx*(h.line or 1/3))) end
                if p.want and s.now>=p.want then p.want,p.on,p.on_t=nil,true,s.now end
                if p.on and h.wakes and s.now-p.on_t>=h.wakes then p.on=false p.up=s.now+1.2 end
                if p.on and p.clock and not h.noclock and s.now-p.clock>=p.bleed then p.hp=0 end
            end
            if p.lying and not limp(p) then
                if not p.rising then p.up=s.now+1.2 p.rising=true
                elseif p.up<=s.now then p.lying,p.rising=false,false end
            elseif limp(p) then p.rising=false end
            local t=s.tracked[p.h]
            if t then t.dtw=dt a.U.ped(t) end
        end
        a.B.update_corpses()
        table.clear(s.pushes)
    end
    function w.run(seconds,stop)
        for _=1,math.floor(seconds/0.04+0.5) do
            w.step()
            if stop and stop() then return true end
        end
        return false
    end
    function w.add(other)
        local p={hp=200,mx=200,fell=-9,rag=0,block=0,up=0,bone=CHEST,armour=0,part=-1,asks=0,broken=0,forced=0,hurt=0,flags={},
            y=6,x=0,speed=0,dropped=0,cries=0,revives=0,how=other or how or {}}
        table.insert(w.order,p)
        p.h=id(#w.order)
        w.people[p.h]=p
        function p.t()return s.tracked[p.h] end
        function p.look()s.reject[p.h]=nil a.T.track(p.h) return p.t() end
        function p.hit(damage,bone,cls)
            s.weapon_cls=cls or "gun"
            if s.weapon_cls=="gun" then s.shot_t=s.now a.Scan.on_h,a.Scan.on_t=p.h,s.now else s.melee_t=s.now end
            p.bone,p.rec=bone or CHEST,true
            p.hp=math.max(0,p.hp-damage)
            w.step()
            p.rec=false
        end
        -- the last bit of health they have, and a light bullet
        function p.down()
            local t=p.t()
            if t and t.state=="watch" then a.W.set_real(t,0.1) end
            p.hit(40)
        end
        function p.is()local t=p.t() return if t==nil then "gone" elseif t.gd then "disabled" else t.state end
        p.look()
        return p
    end
    function w.said(text)return string.find(table.concat(w.logs,"\n"),text,1,true)~=nil end
    local first
    for _=1,n or 1 do first=first or w.add() if #w.order<(n or 1) then w.add() end end
    w.run(0.2)
    return w,w.order[1],a
end

-- The game takes them --------------------------------------------------------------------------------------
do
    local w,p,a=start()
    local t=p.t()
    check("Watched, with the hidden health on and critical hits off",t.buffer>=100000 and p.hp>100000 and p.flags[209]==true)
    p.down()
    check("A deadly shot to the body: asked to go to the game's own state",p.is()=="disabled" and t.state=="downed" and p.forced==1)
    check("With nothing hidden left on them",t.buffer==0 and t.extra==0 and p.mx==200 and p.hp<=100 and p.hp>0)
    check("Critical hits aren't blocked then, and nothing holds their attention",p.flags[209]==false and p.deaf~=true)
    w.run(0.3)
    check("It takes, and it's in the log",p.on and t.gd.took and w.said("it took after") and a.T.Vd.text()=="yes (1 so far)")
    check("At a third of their health",p.hp==66 and t.last_hp==66)
    check("They drop their gun",p.dropped==1)
    w.run(10)
    check("The game's animation is left alone",p.on and p.asks==0 and p.broken==0 and p.forced==1 and p.hurt==0)
    check("Their own clock runs in the game",math.abs(p.bleed-(t.end_t-t.gd.t0))<1.5)
    local left=t.end_t-a.S.now
    check("They bleed to death when it's up",w.run(left+1,function()return p.is()=="gone" end) and p.hp<=0
        and w.said("disabled: %d")==false and a.S.last_event=="disabled: died" and a.S.now<=t.end_t+0.5)
    check("And count as one death",a.S.stats.kills==1)
end
do
    local w,p,a=start({crit_fatal=0})
    local t=p.t()
    p.down()
    w.run(0.3)
    check("Someone who'll live doesn't bleed to death",p.on and not t.fatal and p.bleed==1000)
    check("When their time is up they get back up",w.run(60,function()return p.is()=="watch" end) and p.hp>0 and p.t()==t)
    check("As someone the mod looks after: hidden health, no critical hits",t.buffer>=100000 and p.flags[209]==true and p.mx>100000)
    check("Hurt: they walk like it",t.sore>0 and t.limp>0)
    check("The way up isn't cut off",p.broken==0 and p.asks==0)
    p.down()
    w.run(0.3)
    check("Shot again it starts over",p.is()=="disabled" and p.on)
    w.run(2)
    a.cfg.crit_fatal=1
    w.run(60,function()return p.is()=="watch" end)
    p.down()
    w.run(5)
    check("The game's clock, too",p.on and p.hp>0 and p.t().fatal and p.is()=="disabled")
end
do
    local w,p,a=start(nil,{delay=0.6})
    p.down()
    w.run(0.4)
    check("Slow to take: a second try, the other way",p.is()=="disabled" and p.forced==2 and p.hurt==1)
    w.run(0.6)
    check("And it's still taken",p.on and p.t().gd.took and p.asks==0)
    check("What the second try costs isn't a hit",p.t().wounds==1 and a.S.stats.ground==0)
    w,p,a=start(nil,{delay=1.4,early=true})
    p.down()
    w.run(1.8)
    check("Half an answer at once: it waits for the rest",p.on and p.t().gd.took and p.asks==0)
    w,p,a=start(nil,{second=true})
    p.down()
    w.run(1)
    check("Only the second way works: fine",p.on and p.t().gd.took and p.forced==2)
    w,p,a=start(nil,{mark=true})
    p.down()
    w.run(2)
    check("Only half an answer, but they lie there: it counts",p.on and p.t().gd.took and p.asks==0)
    for _,at in {0.5,0.4,0.25,0.15} do
        for _,now in {true,false} do
            w,p,a=start(nil,{line=at,now=now})
            p.down()
            w.run(2)
            local hits=p.t().wounds
            assert(p.on and p.t().gd.took and p.hp==math.min(100,200*at) and hits==1 and a.S.stats.ground==0,at)
        end
    end
    check("The state begins somewhere else than at a third: fine, and nobody is lifted out of it",true)
    w,p,a=start()
    p.fake=true p.t().walk_override=true
    p.down()
    check("No pretended limp in there",p.fake==false)
    w,p,a=start(nil,{dies=true})
    p.down()
    w.run(0.2)
    check("Someone who drops dead is dead",p.is()=="gone" and p.hp<=0 and a.S.stats.kills==1)
end

-- The bullet knocks them over first ---------------------------------------------------------------------------
do
    local w,p,a=start(nil,{limp=true})
    p.rag,p.lying,p.fell=a.S.now+1.3,true,a.S.now
    p.down()
    check("Limp from the bullet, not down yet: asked all the same",p.is()=="disabled")
    w.run(2.2)
    check("Taken once they're out of it",p.on and p.t().gd.took and p.asks==0)
    w,p,a=start(nil,{limp=true})
    p.rag,p.lying,p.fell=a.S.now+1.3,true,a.S.now-1
    p.hit(40)
    check("On the ground already: that's no reason not to",p.is()=="disabled")
    w.run(2.2)
    check("The game takes it from there",p.on and p.t().gd.took and p.asks==0)
    w,p,a=start(nil,{limp=true})
    p.rag,p.lying,p.fell=a.S.now+1.3,true,a.S.now-1
    p.hit(260)
    check("A deadly one on the ground kills",p.is()=="gone" and p.hp<=0)
    w,p,a=start(nil,{limp=true})
    w.add({})
    p.rag,p.lying,p.fell,p.part=a.S.now+1.3,true,a.S.now-1,0
    a.W.vested(w.order[2].t())
    p.hit(260)
    check("With a vest it disables them",p.is()=="disabled" and p.t().fatal)
    w,p,a=start()
    p.up=a.S.now+1
    p.t().state="watch"
    a.S.shot_t=a.S.now-2
    a.W.start_downed(p.t(),"wounds",CHEST,false)
    check("On their way up only a bullet stops them",p.forced==0)
    w,p,a=start()
    p.down()
    w.run(1)
    p.rag=a.S.now+2 p.lying=true
    w.run(2.5)
    check("Knocked about later: the game goes on with it",p.is()=="disabled" and p.on and p.asks==0)
end

-- The game doesn't ----------------------------------------------------------------------------------------------
do
    local w,p,a=start(nil,{refuse=true},5)
    local t=p.t()
    p.down()
    w.run(1.1)
    check("Refused: down in the mod's own way within a second",p.is()=="downed" and t.kind=="crit" and p.asks>0 and t.fatal)
    check("With the hidden health back on",t.buffer>=100000 and p.hp>100000 and p.flags[209]==true)
    check("And the time they had",t.end_t-a.S.now>20 and w.said("it didn't take"))
    for i=2,3 do w.order[i].down() w.run(1.1) end
    check("Three times and not once: that's it for this session",a.T.Vd.off and a.T.Vd.text()=="no" and w.said("not possible here"))
    local q=w.order[4]
    q.down()
    check("From then on the mod's own way at once",q.is()=="downed" and q.asks>0 and q.forced==0)
    check("Everyone still dies of it",w.run(80,function()return p.hp<=0 and q.hp<=0 end))
end
do
    local w,p,a=start(nil,{refuse=true},5)
    w.order[1].how={}
    for i=1,5 do w.order[i].down() w.run(1.1) end
    check("If it has worked once, one more who won't doesn't end it",not a.T.Vd.off and w.order[5].forced==2)
end

-- What else the game may say ---------------------------------------------------------------------------------------
do
    local w,p,a=start(nil,{dying=true})
    p.down()
    w.run(5)
    check("Counted as dying, but alive: nobody takes them for a body",p.is()=="disabled" and a.S.stats.kills==0 and not a.S.corpse_set[p.h]
        and not a.N.is_dead(p.h))
    check("Dead is dead",w.run(60,function()return p.is()=="gone" end) and a.N.is_dead(p.h) and a.S.stats.kills==1)
    w,p,a=start(nil,{wakes=3})
    p.down()
    w.run(5.5)
    check("Up by themselves with a deadly wound: they die on their feet",p.is()=="dying" and p.t().style=="stagger")
    check("And soon",w.run(20,function()return p.hp<=0 end))
    w,p,a=start({crit_fatal=0},{wakes=3})
    p.down()
    w.run(5.5)
    check("With one they live through: they limp off",p.is()=="watch" and p.t().buffer>=100000 and p.hp>0)
    w,p,a=start(nil,{noclock=true})
    p.down()
    check("The game forgets the time: the mod doesn't",w.run(60,function()return p.is()=="gone" end) and p.hp<=0)
    w,p,a=start({crit_fatal=0},{stays=2})
    p.down()
    check("One revive isn't enough: more",w.run(70,function()return p.is()=="watch" end) and p.revives==3)
    w,p,a=start({crit_fatal=0},{stays=math.huge,noclock=true})
    p.down()
    check("None works: they're the game's",w.run(70,function()return p.is()=="gone" end) and p.hp>0 and p.mx==200 and p.hp<=200)
    check("With an end to it",p.bleed<130)
    p.hit(40)
    check("And left alone while it lasts",p.look()==nil and p.asks==0)
end

-- The rest of a burst, and shots after that ---------------------------------------------------------------------------
do
    local w,p,a=start()
    p.down()
    for _=1,8 do p.hit(40,LEG) w.step() end
    check("The rest of a burst doesn't kill them on the way down",p.is()=="disabled" and p.hp>=60)
    w.run(1)
    local n=0
    while p.hp>0 and n<20 do p.hit(40,LEG) w.run(0.2) n+=1 end
    check("After that every shot counts",p.hp<=0 and n<=3)
    w,p,a=start()
    p.down()
    w.run(1.5)
    local left=p.t().end_t
    p.hit(12,LEG)
    w.run(2)
    check("A light one: they stay in it, with less time left",p.is()=="disabled" and p.on and p.broken==0 and p.asks==0
        and p.t().end_t<left and p.revives==0)
    p.hit(4,CHEST)
    w.run(2)
    check("To the body, too",p.is()=="disabled" and p.on and p.broken==0 and p.asks==0)
    check("The game's clock follows",math.abs(p.bleed-(p.t().end_t-p.t().gd.t0))<1.5)
    w,p,a=start({downed_finish=1})
    p.down()
    w.run(1.5)
    p.hit(20)
    check("Shot again: dies, the setting is the same",p.hp<=0 and p.is()=="gone")
    w,p,a=start()
    p.down()
    w.run(1.5)
    p.hit(30,HEAD)
    w.run(1)
    p.hit(30,HEAD)
    check("Two shots to the head end it",p.hp<=0)
    w,p,a=start({spine_on=true,spine_chance=1})
    p.down()
    if p.is()=="disabled" then
        w.run(1.5)
        p.hit(10,0x41E5D6A1)
        check("A bullet in the spine changes nothing for them",p.is()=="disabled" or p.hp<=0)
    end
end

-- A burst of a strong gun ---------------------------------------------------------------------------------------------------
do
    local w,p,a=start()
    local t=p.t()
    p.hit(104) p.hit(104)
    a.cfg.gun_damage=0.46
    check("Strong bullets: they fall first, with the hidden health on",p.is()=="disabled" and t.gd.wait~=nil and p.forced==0 and p.asks==1
        and t.buffer>=100000 and p.flags[209]==true)
    for _=1,2 do w.run(0.1) p.hit(104) end
    check("It waits as long as bullets come",p.is()=="disabled" and p.forced==0 and t.buffer>=100000)
    w.run(0.3)
    check("And a moment longer",p.forced==0)
    w.run(0.3)
    check("Then it's the game's turn",p.forced==1 and t.buffer==0 and p.hp==66 and p.mx==200 and p.flags[209]==false)
    w.run(1.5)
    check("It takes",p.on and t.gd.took and t.state=="downed")
    local left=p.broken
    w.run(8)
    check("And is left alone",p.broken==left and p.is()=="disabled")
    -- with a vest the rest of the burst doesn't finish them, however long it is
    for _=1,20 do
        w,p,a=start({downed_finish=0.5})
        p.armour=1
        a.W.vested(p.t())
        p.armour=0
        p.hit(104) p.hit(104)
        for _=1,12 do w.run(0.08) if p.t() and p.t().gd and p.t().gd.wait then p.hit(104) end end
        assert(p.hp>0 and p.is()=="disabled","alive")
    end
    check("In a vest they live through the rest of it",true)
    w.run(2.5)
    check("And are disabled then",p.on and p.t().gd.took)
    -- firing without end: two seconds, then it's their own health that counts
    w,p,a=start()
    p.armour=1 a.W.vested(p.t()) p.armour=0
    p.hit(104) p.hit(104)
    local n=0
    while p.hp>0 and n<60 do w.run(0.08) p.hit(104) n+=1 end
    check("Nobody can take a whole magazine",p.hp<=0 and n<=30)
    for more=3,5 do
        w,p,a=start()
        p.hit(104) p.hit(104)
        a.cfg.gun_damage=0.46
        for _=1,more do w.run(0.08) p.hit(104) end
        assert((p.hp<=0)==(more==5),more)
    end
    check("Without a vest five strong bullets more are the end, as before",true)
    w,p,a=start()
    p.fixed=true
    p.hit(104) p.hit(104)
    w.run(1)
    check("If the hidden health doesn't come off after all: the mod's own way",p.is()=="downed" and p.forced==0 and p.t().buffer>0 and a.T.Vd.miss==0)
    w,p,a=start()
    p.hit(104) p.hit(104)
    a.T.forget(p.t(),true,"off")
    check("Let go of in between: their own health, nothing else",p.mx==200 and p.hp<=200 and p.forced==0 and p.bleed==nil)
    w,p,a=start(nil,{refuse=true})
    p.hit(104) p.hit(104)
    w.run(2.5)
    check("Refused after that: the mod's own way as well",p.is()=="downed" and p.t().buffer>=100000 and p.t().kind=="crit")
end

-- Whatever takes over, nothing of the state is left behind
do
    for _,early in {true,false} do
        for _,name in {"start_head","start_daze","start_fade","start_ko","start_dying","start_downed"} do
            local w,p,a=start()
            if early then p.hit(104) p.hit(104) else p.down() w.run(2) end
            local t=p.t()
            assert(t.gd and (t.gd.wait~=nil)==early,name)
            if name=="start_head" then a.W.start_head(t,nil,"shot") elseif name=="start_daze" then a.W.start_daze(t,"head")
            elseif name=="start_fade" then t.fatal=true a.W.start_fade(t) elseif name=="start_ko" then a.W.start_ko(t,"blow","test",false)
            elseif name=="start_dying" then a.W.start_dying(t,nil,"stagger") else a.W.start_downed(t,"spine",nil,true,true,20) end
            w.run(0.2)
            assert(t.gd==nil and t.state~="watch" and t.buffer>=100000 and not p.on and p.bleed==1000 and p.flags[209]==true,name)
        end
    end
    check("Whatever takes over, nothing of the state is left behind",true)
end

-- Out of it by other means ----------------------------------------------------------------------------------------------
do
    local w,p,a=start({ko_fist_min=2,ko_fist_max=2,sucker_chance=0})
    local t=p.t()
    p.y=1
    p.down()
    w.run(1.5)
    for _=1,6 do if t.state=="downed" then p.hit(3,HEAD,"fist") w.run(0.5) end end
    check("Beaten unconscious: that's the mod's, hidden health and all",t.state=="ko" and t.gd==nil and t.buffer>=100000 and p.revives==1)
    w,p,a=start()
    p.down()
    w.run(1.5)
    p.car=true p.speed=9
    a.S.weapon_cls="fist" a.S.shot_t=-10
    p.rec=true p.hp-=20
    w.step()
    check("Run over: dead",p.hp<=0)
    w,p,a=start()
    p.down()
    w.run(2)
    p.carried=true p.on=false
    w.run(40)
    check("Carried: their time stands still",p.is()=="disabled" and p.hp>0)
end

-- Let go of ---------------------------------------------------------------------------------------------------------------
do
    local w,p,a=start()
    p.down()
    w.run(5)
    a.T.forget(p.t(),true,"idle")
    check("Nobody looks after them any more: the game ends it in its own time",p.is()=="gone" and p.on and p.broken==0 and p.bleed>40 and p.bleed<50)
    check("With their own health",p.mx==200 and p.hp==66)
    check("They stay the game's while they're down",p.look()==nil and (a.S.reject[p.h] or 0)>a.S.now and not a.S.corpse_set[p.h])
    p.on=false
    check("Back on their feet they're looked after again",p.look()~=nil and p.t().buffer>=100000)
    w,p,a=start()
    p.down()
    w.run(1)
    local bleed=p.bleed
    a.T.forget(p.t(),true,"zone")
    check("In a club of the other mod no call is made for them",p.bleed==bleed)
end

-- People the game has put there itself ----------------------------------------------------------------------------------------
do
    local w,p,a=start()
    local q=w.add({})
    a.T.forget(q.t(),true,"idle")
    q.on,q.hp=true,66
    check("Disabled before the mod saw them: left alone",q.look()==nil and q.mx==200)
    q.how.dying=true
    check("Also when that counts as dying: no body",q.look()==nil and not a.S.corpse_set[q.h])
    q.how.dying=nil
    q.cold=true
    check("Out cold is something else",q.look()~=nil)
    w,p,a=start()
    q=w.add({})
    a.T.forget(q.t(),true,"idle")
    q.on,w.you=true,true
    check("An answer that says it of you as well means nothing: nobody is left alone for it",q.look()~=nil)
    w,p,a=start(nil,nil)
    local t=p.t()
    p.on=true
    p.hit(p.hp-math.floor(p.mx/3))
    check("A critical hit that came through: they stay in it",p.is()=="disabled" and t.gd.how=="own" and w.said("critical hit came through"))
    w.run(3)
    check("Without the hidden health",p.on and t.buffer==0 and p.mx==200 and p.asks==0)
end

-- Who ------------------------------------------------------------------------------------------------------------------------------
local function share(options,armour,kind,n)
    local w,p,a=start(options,nil,1)
    local got=0
    for _=1,n do
        local q=w.add({})
        q.part=if armour then 40 else -1
        local t=q.t()
        if kind=="dying" then a.S.shot_t=a.S.now a.W.start_dying(t,CHEST)
        elseif kind=="ko" then a.W.start_ko(t,"wounds","test")
        else a.W.start_downed(t,kind,CHEST,true) end
        if t.gd then got+=1 end
        q.hp=0
        if a.S.tracked[q.h] then a.T.forget(t,false) end
        a.S.corpse_set[q.h]=nil
    end
    return got/n
end
do
    local half={game_down=0.5}
    local s=share(half,false,"crit",400)
    check(string.format("Half of them at 50%% (%.2f)",s),s>0.42 and s<0.58)
    s=share(half,true,"crit",400)
    check(string.format("With a vest about nine in ten (%.2f)",s),s>0.82 and s<0.93)
    for _,k in {"leg","leg_fatal","bleed","wounds","drop"} do assert(share({game_down=1},false,k,5)==1,k) end
    check("A bad leg wound, a shot that drops them, bleeding out and giving up count too",true)
    for _,k in {"spine","dying","ko"} do
        assert(share({game_down=1,w_down=0},false,k,5)==0 and share({game_down=1,w_down=0},true,k,5)==1,k)
    end
    check("Paralysed, dying on their feet, passing out: only with a vest",true)
    for _,k in {"gut","car","beaten","fall","wall"} do assert(share({game_down=1},true,k,5)==0,k) end
    check("Winded, run over, beaten, fallen or at a wall: never",true)
    for _,k in {"crit","spine","dying"} do assert(share({game_down=0},true,k,20)==0,k) end
    check("At 0% nobody",calls["PED::_FORCE_AI_INCAPACITATION"]==nil)
end
do
    local w,p,a=start({heart_chance=1,game_down=1})
    p.armour=0 p.part=0
    local q=w.add({})
    q.down()
    check("Someone without a vest can be shot through the heart",q.is()~="disabled")
    p.down()
    check("With one that's shot to pieces they're disabled",p.is()=="disabled" and p.t().heart_t<0 and w.said("(vest)"))
    w,p,a=start({game_down=1})
    p.part=0
    p.t().state="watch"
    a.S.shot_t=a.S.now
    check("A game that says 0 of everyone says nothing about vests",a.W.vested(p.t())==false)
    for _,k in {"water","inside","carried"} do
        w,p,a=start()
        p[k]=true
        p.down()
        assert(p.forced==0 and p.is()~="disabled",k)
    end
    check("Not in water, in a car or in someone's arms",true)
    w,p,a=start()
    p.fixed=true
    p.down()
    w.run(0.2)
    check("If the hidden health can't come off, it's the mod's own way",p.forced==0 and p.is()=="downed" and p.t().buffer>0)
    w,p,a=start({hs_again=0,head_instant=0,w_hs_stand=0,w_hs_seize=0,w_hs_stumble=0,w_hs_down=1,head_fatal_chance=1,head_max=10,pi_head=1})
    p.hit(60,HEAD)
    w.run(0.5)
    check("Shot in the head and lying there: disabled, too",p.on and p.is()=="disabled" and p.t().head_kill==true)
    w,p,a=start({hs_again=1,head_instant=0,head_fatal_chance=1,head_max=10,pi_head=1})
    p.hit(60,HEAD)
    check("Those who keep getting up still do",p.is()=="fade" and p.forced==0)
end
do
    -- headshots they live through, with every way that can go
    local ways={w_hs_stand=1,w_hs_seize=1,w_hs_stumble=1,w_hs_down=1}
    local function heads(game_down,vest,again)
        local w,p,a=start({game_down=game_down,hs_again=again,head_instant=0,head_fatal_chance=0.5,head_max=10,pi_head=1})
        for k,v in ways do a.cfg[k]=v end
        local got,own,right=0,{},true
        for _=1,300 do
            local q=w.add({})
            q.part=if vest then 0 else -1
            local t=q.t()
            q.hit(60,HEAD)
            if t.gd then got+=1 right=right and t.head_kill==true and t.fatal==t.hs_dies and t.end_t-a.S.now>=14
            else own[t.state]=true end
            q.hp=0
            if a.S.tracked[q.h] then a.T.forget(t,false) end
            a.S.corpse_set[q.h]=nil
        end
        assert(right,"The wound is the same")
        return got/300,own
    end
    local s=heads(1,true,0.5)
    check("Shot in the head with a vest, at 100%: all of them",s==1)
    local own
    s,own=heads(0.5,true,1)
    check(string.format("At 50%% half of them (%.2f), the others keep getting up",s),s>0.4 and s<0.75 and own.fade==true)
    s,own=heads(1,false,1)
    check(string.format("Without a vest only those who'd lie there crying (%.2f)",s),s>0.05 and s<0.2 and own.fade and own.ko and own.downed==nil)
    s,own=heads(0,true,0.5)
    check("At 0% nobody, and every other way is still there",s==0 and own.fade and own.head and own.daze and own.ko and own.downed)
end

-- Every shot, every kind of game, everybody: nobody is left unkillable or with health of ours ---------------------------------------------
do
    local kinds={{},{refuse=true},{delay=0.7},{second=true},{mark=true},{dying=true},{wakes=2},{stays=1},{limp=true},{noclock=true},{dies=true}}
    local most,odd=0,0
    for seed=1,12 do
        local w,p,a=start({game_down=0.5,crit_fatal=0.5,downed_finish=0.15,survive_chance=0.7,heart_chance=0.2,body_drop_chance=0.4},nil,1)
        for i=1,22 do
            local q=w.add(table.clone(kinds[(i+seed)%#kinds+1]))
            q.part=if i%3==0 then 0 else -1
        end
        for i,q in w.order do
            local n=0
            while q.hp>0 and n<60 do
                if q.t()==nil and q.look()==nil and q.on~=true then q.look() end
                q.hit(if (n+i)%4==0 then 34 else 45,if (n+i)%5==0 then LEG else CHEST)
                w.run(if n%2==0 then 0.12 else 0.4)
                n+=1
            end
            most=math.max(most,n)
            if q.hp>0 or q.mx>1000 and a.S.tracked[q.h]==nil then odd+=1 end
        end
        a.cfg.enabled=false
        for _,t in table.clone(a.S.tracked) do a.T.forget(t,true) end
        for _,q in w.order do if q.hp>0 and (q.hp>1000 or q.mx>1000) then odd+=1 end end
    end
    check(string.format("Everyone dies when you keep shooting, after %d shots at most",most),odd==0 and most<=30)
end

-- What it costs, the trail, the menu --------------------------------------------------------------------------------------------------------
do
    local w,p,a=start({crit_min_s=60,crit_max_s=60})
    p.down()
    w.run(1)
    count=0
    w.run(4)
    local each=count/100
    check(string.format("Cheap: %.1f calls per look",each),each<7)
    p.t().bleed_slow=0.01
    local before=w.drops
    w.run(3)
    check("Lying still leaves no trail",w.drops==before)
    p.speed=0.5
    w.run(6)
    check("Crawling does",w.drops>before)
    w,p,a=start({game_down=0})
    check("In the menu: off",a.T.Vd.text()=="off")
    a.cfg.game_down=0.5
    check("And not tried yet",a.T.Vd.text()=="not tried yet")
    local function test(name)
        a.cfg.test_kind=assert(table.find(a.lab.TESTS,name),name)
        a.Scan.crosshair_ped=function()return p.h end
        assert(a.lab.request("Run test"),"The test can start")
        a.lab.run_test()
    end
    a.cfg.game_down=0
    test("Disabled")
    check("Main > Test works with the setting off, too",p.is()=="disabled" and a.note()=="Test: Disabled")
    w.run(0.3)
    check("And says if the game took it",p.on and a.note()=="The game took it: disabled")
    w,p,a=start(nil,{refuse=true})
    test("Disabled")
    w.run(1.2)
    check("Or not",p.is()=="downed" and a.note()=="The game didn't take it: the mod's own way" and a.T.Vd.miss==0)
    for _,name in {"Critical","Legs","Bleed","Crawl","Death"} do
        w,p,a=start()
        a.cfg.game_down=1
        p.part=40 a.T.Vd.part_ok=true
        test(name)
        assert(p.forced==0,name)
    end
    check("The other tests show the mod's own way",true)
end
print(passed,"disabled state checks passed")
